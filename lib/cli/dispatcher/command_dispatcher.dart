import 'package:ego/cli/parser/command.dart';

import 'command_registry.dart';

class CommandDispatcher {
  final CommandRegistry _registry = CommandRegistry();

  void dispatch(String name, List<String> args) {
    final command = _registry.getCommand(name);
    if (command == null) {
      print("Command not found");
      return;
    }
    command.execute(args);
  }

  void register({required String name, required Command command}) {
    _registry.register(name: name, command: command);
  }
}
