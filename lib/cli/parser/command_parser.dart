import 'parsed_command.dart';

class CommandParser {
  CommandParser._();

  static ParsedCommand parse(List<String> input) {
    if (input.isEmpty) {
      throw ArgumentError("provided input is empty");
    }
    final String command = input.first;
    final List<String> args = input.skip(1).toList();
    return ParsedCommand(command: command, args: args);
  }
}
