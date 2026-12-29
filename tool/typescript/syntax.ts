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
type Syntax = { start: number; end: number; kind: Kind; whole?: boolean; markers?: boolean[]; mixed?: boolean }
type Site = Syntax & {
  literal?: ts.StringLiteralLike
  reference?: ts.FileReference
  callee?: ts.Identifier
  ambient?: boolean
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
  return {
    ...extent(source, equals ? 'equals' : node.type === 'import_statement' ? 'import' : 'export'),
    whole: node.children.some((c) => c?.type === 'type'),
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

function treeSites(parser: Parser, text: string) {
  const tree = parser.parse(text)
  if (!tree) throw new Error('Syntax parse failed')
  const sites = new Map<number, Syntax>()
  function visit(node: Node, inType: boolean, leading: boolean) {
    let site: Syntax | undefined
    if (node.isError || node.isMissing) {
      site = extent(node, 'gap')
      if (site.start === site.end) {
        if (site.start) site.start--
        else site.end++
      }
    } else if (node.type === 'import_statement' || node.type === 'export_statement') site = statement(node)
    else if (node.type === 'call_expression') site = treeCall(node, inType)
    else if (leading && node.type === 'comment') {
      const match = /^\/\/\/\s*<reference\s+[^>]*?\b(path|types)\s*=\s*("[^"]*"|'[^']*')/i.exec(node.text)
      if (match) {
        const end = node.startIndex + match[0].length
        site = { start: end - match[2].length, end, kind: match[1].toLowerCase() as Kind }
      }
    }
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
function binding(node: ts.Node): ts.Node | undefined {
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
    ts.isModuleDeclaration(node)
  ) {
    if (node.name?.text !== 'require') return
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

function astSites(source: ts.SourceFile) {
  const scopes = new Set<ts.Node>()
  const writes: ts.Identifier[] = []
  const sites: Site[] = []
  for (const [kind, refs] of [
    ['path', source.referencedFiles],
    ['types', source.typeReferenceDirectives]
  ] as const) {
    for (const reference of refs) sites.push({ start: reference.pos - 1, end: reference.end + 1, reference, kind })
  }
  function visit(node: ts.Node) {
    if (
      ts.isBinaryExpression(node) &&
      node.operatorToken.kind >= ts.SyntaxKind.FirstAssignment &&
      node.operatorToken.kind <= ts.SyntaxKind.LastAssignment
    ) {
      assignmentTargets(node.left, writes)
    } else if (
      (ts.isForInStatement(node) || ts.isForOfStatement(node)) &&
      !ts.isVariableDeclarationList(node.initializer)
    ) {
      assignmentTargets(node.initializer, writes)
    }
    const scope = binding(node)
    if (scope) scopes.add(scope)
    function add(operand: ts.Node, kind: Kind, extra: Partial<Site> = {}) {
      if (operand.getStart(source) >= operand.end) {
        sites.push({ start: node.getStart(source), end: node.end, kind: 'gap' })
        return
      }
      if (operand.flags & ts.NodeFlags.ThisNodeHasError) kind = 'gap'
      sites.push({
        start: operand.getStart(source),
        end: operand.end,
        kind,
        ...extra,
        literal: ts.isStringLiteralLike(operand) ? operand : undefined,
        ambient:
          source.isDeclarationFile ||
          !!ts.findAncestor(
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
    ts.forEachChild(node, visit)
  }
  visit(source)
  const shadowed = (node: ts.Node) => ts.findAncestor(node, (n) => scopes.has(n))
  return { sites, shadowed, reassigned: writes.some((write) => !shadowed(write)) }
}

export function inventory(parser: Parser, source: ts.SourceFile) {
  const tree = treeSites(parser, source.text)
  const { sites, shadowed, reassigned } = astSites(source)
  const results: Site[] = []
  for (const site of sites) {
    const other = tree.get(site.start)
    tree.delete(site.start)
    if (
      !other ||
      other.end !== site.end ||
      other.kind !== site.kind ||
      other.whole !== site.whole ||
      other.mixed !== site.mixed ||
      String(other.markers) !== String(site.markers) ||
      (site.whole && site.markers?.includes(true))
    )
      site.kind = 'gap'
    if (site.callee) {
      if (shadowed(site.callee)) continue
      if (reassigned || ts.findAncestor(site.callee, ts.isWithStatement)) site.kind = 'gap'
    }
    results.push(site)
  }
  for (const syntax of tree.values()) results.push({ ...syntax, kind: 'gap' })
  return results.sort((a, b) => a.start - b.start)
}
