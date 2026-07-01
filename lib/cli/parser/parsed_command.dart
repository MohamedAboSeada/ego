class ParsedCommand {
  final String _command;
  final List<String> _args;

  ParsedCommand({required String command, required List<String> args})
    : _command = command,
      _args = args;

  String get command => _command;
  List<String> get args => _args;
}
