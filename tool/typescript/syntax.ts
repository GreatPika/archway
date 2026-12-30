import ts from 'typescript'
import { Node, Parser } from 'web-tree-sitter'

type Kind =
  | 'import'
  | 'export'
  | 'require'
  | 'dynamic_import'
  | 'import_type'
  | 'path'
  | 'types'
  | 'equals'
  | 'gap'
type Syntax = {
  start: number
  end: number
  kind: Kind
  whole?: boolean
  markers?: boolean[]
  mixed?: boolean
  resolutionMode?: ts.ResolutionMode
  recoveredType?: number
  parameterError?: boolean
}
type Site = Syntax & {
  literal?: ts.StringLiteralLike
  reference?: ts.FileReference
  callee?: ts.Identifier
  ambient?: boolean
  ambientLoader?: boolean
  constEnumShadow?: boolean
  writeWhenErased?: boolean
}

function children(node: Node) {
  return node.namedChildren.filter((n): n is Node => !!n && n.type !== 'comment')
}

function unwrap(node: Node | null): Node | null {
  while (node?.type === 'parenthesized_expression') node = children(node)[0]
  return node
}

function extent(node: Node, kind: Kind): Syntax {
  return { start: node.startIndex, end: node.endIndex, kind }
}

// Grammar 0.23.2 puts the type token in an ERROR before a star export.
// Keep the error until the independent AST confirms the same declaration.
function starMarker(node: Node) {
  if (node.type !== 'export_statement' || !node.hasError) return
  const [, marker, star, from, source] = node.children.filter((c) => c && c.type !== 'comment')
  if (
    marker?.isError &&
    marker.childCount === 1 &&
    marker.firstChild?.type === 'type' &&
    (star?.type === '*' || star?.type === 'namespace_export') &&
    !star.hasError &&
    from?.type === 'from' &&
    !from.isMissing &&
    source?.type === 'string' &&
    !source.hasError
  )
    return marker.startIndex
}

function statement(node: Node): Syntax | undefined {
  const clause = children(node).find((c) =>
    ['import_clause', 'export_clause', 'import_require_clause'].includes(c.type)
  )
  const equals = clause?.type === 'import_require_clause'
  const source = (equals ? clause : node).childForFieldName('source')
  if (!source) return
  const named =
    clause?.type === 'import_clause' ? children(clause).find((c) => c.type === 'named_imports') : clause
  const markers = named && !equals ? children(named).map((n) => n.firstChild?.type === 'type') : []
  const recoveredType = starMarker(node)
  return {
    ...extent(source, equals ? 'equals' : node.type === 'import_statement' ? 'import' : 'export'),
    recoveredType,
    whole: recoveredType !== undefined || node.children.some((c) => c?.type === 'type'),
    markers,
    mixed: !!(markers.length && clause && clause !== named && children(clause).length > 1)
  }
}

function treeCall(node: Node, inType: boolean): Syntax | undefined {
  const fn = unwrap(node.childForFieldName('function'))
  if (!fn) return
  const kind =
    fn.type === 'import'
      ? inType
        ? 'import_type'
        : 'dynamic_import'
      : fn.type === 'identifier' && fn.text === 'require'
        ? 'require'
        : undefined
  if (!kind) return
  const args = node.childForFieldName('arguments')
  const operand = args && unwrap(children(args)[0])
  return extent(operand ?? node, kind)
}

function directive(node: Node): Syntax | undefined {
  const text = node.text
  if (!/^\/\/\/\s*<reference\s/i.test(text)) return
  let site: Syntax | undefined
  let mode: string | undefined
  // Consume quoted attribute values whole, including any embedded '>'.
  for (const match of text.matchAll(/>|\s([\w:.-]+)\s*=\s*("[^"]*"|'[^']*')/g)) {
    if (match[0] === '>') break
    const name = match[1].toLowerCase()
    if (!site && (name === 'types' || name === 'path')) {
      const end = node.startIndex + match.index + match[0].length
      site = { start: end - match[2].length, end, kind: name }
    }
    if (name === 'resolution-mode') mode = match[2].slice(1, -1)
  }
  // The AST drops invalid modes, making them indistinguishable from an omitted attribute.
  if (site?.kind === 'types') {
    if (mode === 'import') site.resolutionMode = ts.ModuleKind.ESNext
    else if (mode === 'require') site.resolutionMode = ts.ModuleKind.CommonJS
    else if (mode !== undefined) site.kind = 'gap'
  }
  return site
}

function treeSites(parser: Parser, text: string) {
  const tree = parser.parse(text)
  if (!tree) throw new Error('Syntax parse failed')
  const sites = new Map<number, Syntax>()
  function visit(node: Node, inType: boolean, leading: boolean) {
    let site: Syntax | undefined
    if (node.isError || node.isMissing) {
      site = extent(node, 'gap')
      if (node.isError && (node.parent?.type === 'type_parameters' || node.parent?.type === 'type_parameter'))
        site.parameterError = true
      if (site.start === site.end) {
        if (site.start) site.start--
        else site.end++
      }
    } else if (node.type === 'import_statement' || node.type === 'export_statement') site = statement(node)
    else if (node.type === 'call_expression') site = treeCall(node, inType)
    else if (leading && node.type === 'comment') site = directive(node)
    if (site) sites.set(site.start, site)
    const type =
      inType ||
      node.type.endsWith('_type') ||
      [
        'constraint',
        'type_annotation',
        'type_alias_declaration',
        'type_query',
        'type_arguments',
        'type_predicate',
        'interface_declaration'
      ].includes(node.type)
    for (const child of node.children) {
      if (!child || (!child.isNamed && !child.isMissing)) continue
      const assertionType =
        (node.type === 'as_expression' || node.type === 'satisfies_expression') &&
        child.id !== node.firstNamedChild?.id
      visit(child, type || assertionType, leading && node.type === 'program')
      if (child.type !== 'comment' && child.type !== 'hash_bang_line') leading = false
    }
  }
  try {
    visit(tree.rootNode, false, true)
    return sites
  } finally {
    tree.delete()
  }
}

function binds(name: ts.BindingName): boolean {
  return ts.isIdentifier(name)
    ? name.text === 'require'
    : name.elements.some((e) => ts.isBindingElement(e) && binds(e.name))
}

// Collect scopes before classifying any call, including later declarations.
function binding(node: ts.Node, namespaces: Set<ts.ModuleDeclaration>): ts.Node | undefined {
  if (ts.isParameter(node)) return binds(node.name) ? node.parent : undefined
  if (ts.isVariableDeclaration(node)) {
    if (!binds(node.name)) return
    if (ts.isCatchClause(node.parent)) return node.parent
    const block = node.parent.flags & ts.NodeFlags.BlockScoped
    return ts.findAncestor(
      node.parent,
      (n) =>
        ts.isSourceFile(n) ||
        (ts.isBlock(n) && ts.isFunctionLike(n.parent)) ||
        ts.isModuleBlock(n) ||
        ts.isClassStaticBlockDeclaration(n) ||
        (!!block &&
          (ts.isBlock(n) ||
            ts.isCaseBlock(n) ||
            ts.isForStatement(n) ||
            ts.isForOfStatement(n) ||
            ts.isForInStatement(n)))
    )
  }
  if (ts.isClassExpression(node) || ts.isFunctionExpression(node))
    return node.name?.text === 'require' ? node : undefined
  if (
    ts.isImportClause(node) ||
    ts.isNamespaceImport(node) ||
    ts.isImportSpecifier(node) ||
    ts.isImportEqualsDeclaration(node)
  ) {
    if (node.name?.text !== 'require' || ts.isTypeOnlyImportDeclaration(node)) return
  } else if (
    ts.isClassDeclaration(node) ||
    ts.isFunctionDeclaration(node) ||
    ts.isEnumDeclaration(node) ||
    (ts.isModuleDeclaration(node) && ts.isIdentifier(node.name))
  ) {
    if (node.name?.text !== 'require') return
    if (ts.isModuleDeclaration(node)) {
      if (!namespaces.has(node)) return
      if (ts.isModuleDeclaration(node.parent)) return node
    }
  } else return
  return ts.findAncestor(
    node.parent,
    (n) => ts.isBlock(n) || ts.isModuleBlock(n) || ts.isSourceFile(n) || ts.isCaseBlock(n)
  )
}

function strip(node: ts.Expression): ts.Expression {
  while (ts.isParenthesizedExpression(node)) node = node.expression
  return node
}

function assignmentTargets(expr: ts.Expression, writes: ts.Identifier[]) {
  let target = strip(expr)
  while (
    ts.isAsExpression(target) ||
    ts.isTypeAssertionExpression(target) ||
    ts.isNonNullExpression(target) ||
    ts.isSatisfiesExpression(target)
  ) {
    target = strip(target.expression)
  }
  if (ts.isIdentifier(target) && target.text === 'require') writes.push(target)
  else if (ts.isArrayLiteralExpression(target)) {
    for (const element of target.elements) assignmentTargets(element, writes)
  } else if (ts.isObjectLiteralExpression(target)) {
    for (const member of target.properties) {
      if (ts.isShorthandPropertyAssignment(member)) assignmentTargets(member.name, writes)
      else if (ts.isPropertyAssignment(member)) assignmentTargets(member.initializer, writes)
      else if (ts.isSpreadAssignment(member)) assignmentTargets(member.expression, writes)
    }
  } else if (ts.isSpreadElement(target)) assignmentTargets(target.expression, writes)
  // Defaulted elements are assignment expressions visited by the AST walk.
}

// Tree-sitter may recover either the variance keyword or the parameter name.
function variance(node: ts.TypeParameterDeclaration, ranges: Map<number, number>) {
  const modifiers = node.modifiers
  if (
    !modifiers?.length ||
    !(
      ts.isTypeAliasDeclaration(node.parent) ||
      ts.isClassLike(node.parent) ||
      ts.isInterfaceDeclaration(node.parent)
    )
  )
    return
  const [first, second] = modifiers
  if (
    modifiers.length > 2 ||
    (first.kind !== ts.SyntaxKind.InKeyword && first.kind !== ts.SyntaxKind.OutKeyword) ||
    (second && (first.kind !== ts.SyntaxKind.InKeyword || second.kind !== ts.SyntaxKind.OutKeyword))
  )
    return
  ranges.set(first.getStart(), modifiers[modifiers.length - 1].end)
  ranges.set((second ?? node.name).getStart(), node.name.end)
}

function astSites(source: ts.SourceFile) {
  const varianceRanges = new Map<number, number>()
  const variances: ts.TypeParameterDeclaration[] = []
  const malformedLists = new Set<ts.Node>()
  let syntaxErrors = 0
  const scopes = new Set<ts.Node>()
  const ambientScopes = new Set<ts.Node>()
  const constEnumScopes = new Set<ts.Node>()
  const namespaces = new Set<ts.ModuleDeclaration>()
  const constEnumOnly = new Set<ts.Node>()
  function namespaceValue(node: ts.Node, preserve: boolean): boolean {
    if (constEnumOnly.has(node)) return preserve
    if (ts.isModuleDeclaration(node)) return namespaces.has(node)
    if (ts.isModuleBlock(node)) return node.statements.some((statement) => namespaceValue(statement, preserve))
    if (ts.isImportEqualsDeclaration(node))
      return !node.isTypeOnly && !!node.modifiers?.some((m) => m.kind === ts.SyntaxKind.ExportKeyword)
    return (
      !ts.isInterfaceDeclaration(node) && !ts.isTypeAliasDeclaration(node) && !ts.isTypeOnlyExportDeclaration(node)
    )
  }
  const writes: ts.Identifier[] = []
  const sites: Site[] = []
  for (const [kind, refs] of [
    ['path', source.referencedFiles],
    ['types', source.typeReferenceDirectives]
  ] as const) {
    for (const reference of refs) sites.push({ start: reference.pos - 1, end: reference.end + 1, reference, kind })
  }
  function visit(node: ts.Node) {
    const before = syntaxErrors
    if (node.flags & ts.NodeFlags.ThisNodeHasError) syntaxErrors++
    if (
      ts.isBinaryExpression(node) &&
      node.operatorToken.kind >= ts.SyntaxKind.FirstAssignment &&
      node.operatorToken.kind <= ts.SyntaxKind.LastAssignment
    ) {
      assignmentTargets(node.left, writes)
    } else if (
      (ts.isPrefixUnaryExpression(node) || ts.isPostfixUnaryExpression(node)) &&
      (node.operator === ts.SyntaxKind.PlusPlusToken || node.operator === ts.SyntaxKind.MinusMinusToken)
    ) {
      assignmentTargets(node.operand, writes)
    } else if (
      (ts.isForInStatement(node) || ts.isForOfStatement(node)) &&
      !ts.isVariableDeclarationList(node.initializer)
    ) {
      assignmentTargets(node.initializer, writes)
    }
    const index = sites.length
    function add(operand: ts.Node, kind: Kind, extra: Partial<Site> = {}) {
      if (operand.getStart(source) >= operand.end) {
        sites.push({ start: node.getStart(source), end: node.end, kind: 'gap' })
        return
      }
      sites.push({
        start: operand.getStart(source),
        end: operand.end,
        kind,
        ...extra,
        literal: ts.isStringLiteralLike(operand) ? operand : undefined,
        ambient: !!ts.findAncestor(
          node,
          (n) =>
            ts.canHaveModifiers(n) && !!ts.getModifiers(n)?.some((m) => m.kind === ts.SyntaxKind.DeclareKeyword)
        )
      })
    }
    if (ts.isImportDeclaration(node) || ts.isExportDeclaration(node)) {
      const imp = ts.isImportDeclaration(node)
      const named = imp ? node.importClause?.namedBindings : node.exportClause
      const markers =
        named && (ts.isNamedImports(named) || ts.isNamedExports(named))
          ? named.elements.map((e) => e.isTypeOnly)
          : []
      if (node.moduleSpecifier)
        add(node.moduleSpecifier, imp ? 'import' : 'export', {
          whole: imp ? !!node.importClause?.isTypeOnly : node.isTypeOnly,
          markers,
          mixed: !!(markers.length && imp && node.importClause?.name)
        })
    } else if (ts.isImportEqualsDeclaration(node) && ts.isExternalModuleReference(node.moduleReference)) {
      add(node.moduleReference.expression, 'equals', { whole: node.isTypeOnly, markers: [], mixed: false })
    } else if (ts.isImportTypeNode(node)) {
      add(ts.isLiteralTypeNode(node.argument) ? node.argument.literal : node.argument, 'import_type')
    } else if (ts.isCallExpression(node)) {
      const fn = strip(node.expression)
      const operand = node.arguments.length ? strip(node.arguments[0]) : node
      if (fn.kind === ts.SyntaxKind.ImportKeyword) add(operand, 'dynamic_import')
      if (ts.isIdentifier(fn) && fn.text === 'require') add(operand, 'require', { callee: fn })
    }
    const site = sites[index]
    ts.forEachChild(node, visit)
    // Classify nested namespaces first. A type-only body creates no runtime object.
    if (ts.isEnumDeclaration(node) && node.modifiers?.some((m) => m.kind === ts.SyntaxKind.ConstKeyword))
      constEnumOnly.add(node)
    if (ts.isModuleDeclaration(node) && node.body && namespaceValue(node.body, true)) {
      namespaces.add(node)
      if (!namespaceValue(node.body, false)) constEnumOnly.add(node)
    }
    const scope = binding(node, namespaces)
    if (scope) {
      // An ambient declaration describes an existing loader without binding it at runtime.
      const declaration = ts.isVariableDeclaration(node) ? node.parent.parent : node
      if (ts.canHaveModifiers(declaration) &&
          ts.getModifiers(declaration)?.some(m => m.kind === ts.SyntaxKind.DeclareKeyword))
        ambientScopes.add(scope)
      else (constEnumOnly.has(node) ? constEnumScopes : scopes).add(scope)
    }
    if (site && syntaxErrors !== before) site.kind = 'gap'
    // Parser recovery can put a missing separator error on the next name.
    if (ts.isTypeParameterDeclaration(node)) {
      if (syntaxErrors !== before || !node.name.text) malformedLists.add(node.parent)
      else if (node.modifiers?.length) variances.push(node)
    }
  }
  visit(source)
  for (const parameter of variances) {
    if (!malformedLists.has(parameter.parent)) variance(parameter, varianceRanges)
  }
  function shadowed(node: ts.Node) {
    let conditional = false
    for (let child = node; child.parent; child = child.parent) {
      // Parameter decorators, method decorators and computed names precede parameter scope.
      if (ts.isDecorator(child) && ts.isParameter(child.parent)) {
        child = child.parent
        continue
      }
      if (constEnumScopes.has(child.parent)) conditional = true
      if (!scopes.has(child.parent)) continue
      if ((ts.isComputedPropertyName(child) || ts.isDecorator(child)) && ts.isFunctionLike(child.parent)) continue
      return 'always'
    }
    return conditional ? 'preserved' : undefined
  }
  let reassigned = false
  let writeWhenErased = false
  for (const write of writes) {
    const shadow = shadowed(write)
    if (!shadow) reassigned = true
    else if (shadow === 'preserved') writeWhenErased = true
  }
  return { sites, shadowed, ambientScopes, varianceRanges, reassigned, writeWhenErased }
}

export function inventory(parser: Parser, source: ts.SourceFile) {
  const tree = treeSites(parser, source.text)
  const { sites, shadowed, ambientScopes, varianceRanges, reassigned, writeWhenErased } = astSites(source)
  const results: Site[] = []
  for (const site of sites) {
    const other = tree.get(site.start)
    tree.delete(site.start)
    if (
      !other ||
      other.end !== site.end ||
      other.kind !== site.kind ||
      other.resolutionMode !== site.reference?.resolutionMode ||
      other.whole !== site.whole ||
      other.mixed !== site.mixed ||
      String(other.markers) !== String(site.markers) ||
      (site.whole && site.markers?.includes(true))
    )
      site.kind = 'gap'
    else if (other.recoveredType !== undefined) tree.delete(other.recoveredType)
    if (site.callee) {
      const shadow = shadowed(site.callee)
      if (shadow === 'always') continue
      // A reference to the local declaration is expected, not a competing callee.
      site.ambientLoader = !!ts.findAncestor(site.callee, n => ambientScopes.has(n))
      site.constEnumShadow = shadow === 'preserved'
      site.writeWhenErased = writeWhenErased
      if (reassigned || ts.findAncestor(site.callee, ts.isWithStatement)) site.kind = 'gap'
    }
    if (!site.literal && !site.reference) site.kind = 'gap'
    results.push(site)
  }
  for (const syntax of tree.values()) {
    if (syntax.parameterError && varianceRanges.get(syntax.start) === syntax.end) continue
    results.push({ ...syntax, kind: 'gap' })
  }
  results.sort((a, b) => a.start - b.start || a.end - b.end)
  // Nested calls may report the same unknown operand, e.g. require(require()).
  return results.filter((site, i) => {
    const prev = results[i - 1]
    return site.kind !== 'gap' || prev?.kind !== 'gap' || prev.start !== site.start || prev.end !== site.end
  })
}
