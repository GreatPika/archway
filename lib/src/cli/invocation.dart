import '../bootstrap/bootstrap.dart';
import '../core/plan/repository_path.dart';
import '../core/plan/project_format.dart';

const policyCommands = {
  'validate',
  'owner',
  'node',
  'subsystem',
  'allows',
  'check',
  'export',
};

// Arity and command admission share one option grammar. Command recovery uses
// the same arity as lexical scanning, including when admission later fails.
const _optionGrammar = {
  '--root': (value: true, commands: Invocation.commands),
  '--policy': (value: true, commands: policyCommands),
  '--offline': (value: true, commands: {'setup'}),
  '--template': (value: true, commands: {'init'}),
  '--check': (value: false, commands: {'skill'}),
  '--dir': (value: true, commands: {'skill'}),
  '--no-skill': (value: false, commands: {'init'}),
  '--dry-run': (value: false, commands: {'init'}),
  '--path': (value: true, commands: {'node'}),
  '--paths': (value: false, commands: {'allows'}),
  '--dependency': (value: false, commands: {'allows'}),
  '--specifier': (value: true, commands: {'allows'}),
  '--target-file': (value: true, commands: {'allows'}),
  '--limit': (value: true, commands: {'node'}),
  '--offset': (value: true, commands: {'node'}),
  '--actual': (value: false, commands: {'export'}),
  '--format': (value: true, commands: {'export'}),
  '--detail': (value: true, commands: {'check'}),
  '--explorer-dictionary': (value: true, commands: {'export'}),
  '--out': (value: true, commands: {'export'}),
  '--overwrite': (value: false, commands: {'export'}),
};

typedef _Argument = ({String text, bool option, bool equals, String? value});

// Delimiter handling, equals syntax and one-value consumption form one lexical
// state machine. Its tokens also recover command identity after admission fails.
// ignore: cyclomatic-complexity, halstead-volume
List<_Argument> _scan(List<String> args) {
  final result = <_Argument>[];
  var ended = false;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (!ended && arg == '--') {
      ended = true;
      continue;
    }
    final option = !ended && arg.startsWith('-');
    final equals = option ? arg.indexOf('=') : -1;
    final text = equals < 0 ? arg : arg.replaceRange(equals, arg.length, '');
    var value = equals < 0 ? null : arg.replaceRange(0, equals + 1, '');
    if (option &&
        equals < 0 &&
        _optionGrammar[text]?.value == true &&
        i + 1 < args.length &&
        !args[i + 1].startsWith('--')) {
      value = args[++i];
    }
    result.add((text: text, option: option, equals: equals >= 0, value: value));
  }
  return result;
}

// One mutable invocation owns the ordered admission stages: later normalization
// deliberately cannot replace the earlier grammar error or partial metadata.
// Splitting that state across stage owners would duplicate the invocation.
// ignore: weighted-methods-per-class, number-of-methods
class Invocation {
  String? command;
  final options = <String, String>{};
  final operands = <String>[];
  static const exportFormats = {'mermaid', 'html'};
  static const commands = {'init', ...policyCommands, 'skill', 'setup'};

  bool get requiresInspection =>
      command == 'check' || options.containsKey('--actual');

  Map<String, Object?> get exportPayload {
    String? out;
    try {
      final raw = options['--out'];
      if (raw != null) out = normalizeRepositoryPath(raw, file: true);
    } on FormatException {
      // Invalid or unavailable parsing is explicitly null in diagnostics.
    }
    final format = options['--format'];
    return {
      'format': exportFormats.contains(format) ? format : null,
      'out': out,
    };
  }

  void parse(List<String> args) {
    final scanned = _scan(args);
    final recognized = scanned.where((arg) => !arg.option).firstOrNull?.text;
    command = commands.contains(recognized) ? recognized : null;
    _acceptArguments(scanned);
    _admitOptions();
    _admitDependencyUsage();
    _normalizeQueryPaths();
    _admitOutput();
    _admitPagination();
    _normalizeSelection();
    _admitInit();
    if (command == 'setup' && operands.single != 'typescript') {
      throw const FormatException('Expected setup typescript.');
    }
    if (command == 'skill') _admitSkill(operands.single, options);
  }

  // Command admission precedes operand arity, whose node modes depend on the
  // scanned --path option and whether an ID operand was provided.
  // ignore: cyclomatic-complexity
  void _acceptArguments(List<_Argument> args) {
    var commandSeen = false;
    for (final arg in args) {
      if (arg.option) {
        _acceptOption(arg, commandSeen);
      } else if (!commandSeen) {
        if (!commands.contains(arg.text)) {
          throw FormatException('Unknown command: ${arg.text}.');
        }
        command = arg.text;
        commandSeen = true;
      } else {
        operands.add(arg.text);
      }
    }
    if (command == null) throw const FormatException('A command is required.');
    final expected = command == 'allows'
        ? 2
        : command == 'owner' ||
              command == 'skill' ||
              command == 'setup' ||
              ((command == 'node' && !options.containsKey('--path') ||
                      command == 'subsystem') &&
                  operands.isNotEmpty)
        ? 1
        : 0;
    if (operands.length != expected) {
      throw const FormatException('Wrong number of operands.');
    }
  }

  // Keep option admission and mutation ordered: unsupported, placement,
  // duplicate, --paths position, then value arity and availability.
  // ignore: cyclomatic-complexity
  void _acceptOption(_Argument arg, bool commandSeen) {
    final flag = arg.text;
    final grammar = _optionGrammar[flag];
    if (grammar == null) throw FormatException('Unsupported option: $flag.');
    if (!commandSeen && flag != '--root') {
      throw const FormatException('Only --root may precede the command.');
    }
    if (options.containsKey(flag)) {
      throw FormatException('Repeated option: $flag.');
    }
    if ((flag == '--paths' || flag == '--dependency') && operands.isNotEmpty) {
      throw FormatException('$flag requires two following operands.');
    }
    if (!grammar.value) {
      if (arg.equals) throw FormatException('$flag takes no value.');
      options[flag] = '';
    } else {
      final value = arg.value;
      if (value == null) throw FormatException('Missing value for $flag.');
      options[flag] = value;
      if (value.isEmpty) throw FormatException('Empty value for $flag.');
    }
  }

  void _admitDependencyUsage() {
    final dependency = options.containsKey('--dependency');
    if (!dependency) {
      if (options.containsKey('--specifier') ||
          options.containsKey('--target-file')) {
        throw const FormatException('Named options require --dependency.');
      }
      return;
    }
    if (options.containsKey('--paths')) {
      throw const FormatException('--dependency and --paths are exclusive.');
    }
    operands[0] = normalizeRepositoryPath(operands[0], file: true);
    final target = options['--target-file'];
    if (target != null) {
      options['--target-file'] = normalizeRepositoryPath(target, file: true);
    }
  }

  void admitDependency(Map<String, ProjectFormat> formatsByNamespace) {
    if (!options.containsKey('--dependency')) return;
    final selector = operands[1];
    final format = formatsByNamespace[selector.split(':').first];
    if (format == null || !format.admitsUseSelector(selector)) {
      throw const FormatException('Invalid dependency selector.');
    }
    final specifier = options['--specifier'];
    if (specifier != null && !format.admitsUseSpecifier(selector, specifier)) {
      throw const FormatException(
        'The --specifier URI must identify the selected dependency key.',
      );
    }
  }

  void _normalizeQueryPaths() {
    if (command == 'owner') operands[0] = normalizeRepositoryPath(operands[0]);
    if (command == 'allows' && options.containsKey('--paths')) {
      for (var i = 0; i < operands.length; i++) {
        operands[i] = normalizeRepositoryPath(operands[i], file: true);
      }
    }
    final target = options['--path'];
    if (target != null) options['--path'] = normalizeRepositoryPath(target);
  }

  void _admitOptions() {
    if (options.keys.any(
      (flag) => _optionGrammar[flag]?.commands.contains(command) != true,
    )) {
      throw FormatException('An option is incompatible with $command.');
    }
    if (options.containsKey('--overwrite') && !options.containsKey('--out')) {
      throw const FormatException('--overwrite requires --out.');
    }
  }

  void _admitOutput() {
    final out = options['--out'];
    if (out != null) {
      options['--out'] = normalizeRepositoryPath(out, file: true);
    }
    final format = options['--format'];
    if (command == 'export') {
      if (!exportFormats.contains(format)) {
        throw FormatException(
          'export requires --format ${Invocation.exportFormats.join('|')}.',
        );
      }
      final dictionaryPath = options['--explorer-dictionary'];
      if (dictionaryPath != null) {
        if (format != 'html') {
          throw const FormatException(
            '--explorer-dictionary requires --format html.',
          );
        }
        options['--explorer-dictionary'] = normalizeRepositoryPath(
          dictionaryPath,
          file: true,
        );
      }
    }
    if (options.containsKey('--detail') && options['--detail'] != 'full') {
      throw const FormatException('--detail supports only full.');
    }
  }

  void _admitPagination() {
    if (command != 'node') return;
    for (final flag in ['--limit', '--offset']) {
      final raw = options[flag];
      if (raw == null) continue;
      final number = int.tryParse(raw);
      if (operands.isNotEmpty ||
          options.containsKey('--path') ||
          !RegExp(r'^[0-9]+$').hasMatch(raw) ||
          number == null ||
          number < (flag == '--limit' ? 1 : 0)) {
        throw const FormatException(
          'Pagination requires nonnegative catalogue integers and a positive limit.',
        );
      }
    }
  }

  void _normalizeSelection() {
    final root = options['--root'];
    if (root != null && RegExp(r'[\x00-\x1f\x7f]').hasMatch(root)) {
      throw const FormatException('--root contains control characters.');
    }
    final policy = options['--policy'];
    if (policy != null) {
      try {
        options['--policy'] = normalizeRepositoryPath(policy, file: true);
      } on FormatException catch (_, stack) {
        Error.throwWithStackTrace(
          const FormatException(
            '--policy must be a portable root-relative file path.',
          ),
          stack,
        );
      }
    }
  }

  void _admitInit() {
    if (command != 'init') return;
    options.putIfAbsent('--template', () => 'dart');
    if (!Bootstrap.templates.contains(options['--template'])) {
      throw const FormatException('Expected --template dart or typescript.');
    }
  }
}

void _admitSkill(String action, Map<String, String> options) {
  if (action != 'sync') throw const FormatException('Expected skill sync.');
  final directory = options['--dir'];
  if (directory != null) {
    final normalized = normalizeRepositoryPath(directory, directory: true);
    options['--dir'] = normalized == './' ? '' : normalized;
  }
}

const _prefix = 'archway [--root ROOT] ';
const _policy = '[--policy PATH]';
const commandSynopsis = '${_prefix}COMMAND [OPTIONS] [OPERANDS]';

final _help = {
  'init': (
    forms: ['[--template TEMPLATE] [--dry-run] [--no-skill]'],
    description: 'Creates architecture.yaml and the project skill unless --no-skill is set. Never overwrites files. Templates: dart (default), typescript.',
  ),
  'setup': (
    forms: ['typescript [--offline FILE]'],
    description: 'Install the verified TypeScript component in the user store. Use a local archive with --offline. Node is installed separately.',
  ),
  'skill': (
    forms: ['sync [--dir DIR] [--check]'],
    description: 'Install or update archway/SKILL.md under DIR (default .agents/skills). --check reports drift without writing.',
  ),
  'validate': (
    forms: [_policy],
    description: 'Validates the declared policy without compiler runtimes.',
  ),
  'owner': (
    forms: ['$_policy PATH'],
    description: 'Returns lexical ownership for an existing or future path. Square brackets are literal.',
  ),
  'node': (
    forms: [
      '$_policy [--limit N] [--offset N]',
      '$_policy ID',
      '$_policy --path PATH',
    ],
    description: 'Returns the complete sorted catalogue or full direct module context. Only explicit pagination omits entries.',
  ),
  'subsystem': (
    forms: ['[ID] $_policy'],
    description: 'Returns the complete subsystem catalogue or immediate ID context without compiler runtimes.',
  ),
  'check': (
    forms: ['$_policy [--detail full]'],
    description: 'Checks the independently enumerated source corpus against declared boundaries.',
  ),
  'allows': (
    forms: [
      '$_policy FROM_ID TO_ID',
      '$_policy --paths FROM TO',
      '$_policy --dependency FROM_PATH KEY [--specifier URI] [--target-file PATH]',
    ],
    description: 'Checks module permission or one planned file or named dependency. Run check for transitive paths in existing code.',
  ),
  'export': (
    forms: [
      "$_policy [--actual] --format ${Invocation.exportFormats.join('|')} [--explorer-dictionary PATH] [--out PATH [--overwrite]]",
    ],
    description: 'Exports declared permissions by default. --actual checks prepared projects and maps observed dependencies, including violations and gaps. Mermaid or standalone HTML goes to stdout or the file; JSON diagnostics go to stderr. --explorer-dictionary supplies a root-relative Explorer interface dictionary for HTML only.',
  ),
};

Iterable<String> _forms(String command) =>
    _help[command]!.forms.map((form) => '$command $form');

List<String> get commandGrammar => _grammar(Invocation.commands);

List<String> get policyCommandGrammar => _grammar(policyCommands);

List<String> _grammar(Iterable<String> commands) => [
  commandSynopsis,
  '',
  for (final command in commands) ..._forms(command),
];

String invocationHelp(String? command) {
  if (command == null) {
    return '$commandSynopsis\nCommands: ${Invocation.commands.join(', ')}.\nUse COMMAND --help or --version. Operational results use JSON; check accepts --detail full for complete evidence. Mermaid or HTML export with separate JSON diagnostics.\n'
        'Init creates policy v5 at ./ for Dart by default. Prepare packages before checking. TypeScript and mixed checks need system Node and setup typescript. Dart alone needs neither.\n'
        'Save policy, release and readers. Adapt readers to JSON v7, set version to 5 manually, then validate before check. Restore all three to roll back.';
  }
  return [
    for (final form in _forms(command)) '$_prefix$form',
    _help[command]!.description,
  ].join('\n');
}
