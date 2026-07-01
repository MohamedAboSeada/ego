import 'dart:collection';

import '../parser/command.dart';

class CommandRegistry {
  final HashMap<String, Command> _commands = HashMap();

  void register({required String name, required Command command}) {
    _commands.putIfAbsent(name, () => command);
  }

  Command? getCommand(String name) {
    return _commands[name];
  }
}
