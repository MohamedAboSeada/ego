import 'dart:io';

import 'package:dart_console/dart_console.dart';
import 'package:ego/locator/locator.dart';
import 'package:path/path.dart' as p;

import '../cli/parser/command.dart';
import '../config/config_manager.dart';
import '../db/database_service.dart';

class InitCommand implements Command {
  final console = locator<Console>();

  @override
  void execute(List<String> args) {
    String egoDir = p.join(p.current, ".ego");
    bool isExist = Directory(egoDir).existsSync();
    if (!isExist) {
      final config = ConfigManager()..init();
      DatabaseService().init(config.baseDir);
      _createActivateScript(config.baseDir);
      console.writeLine("✅ Init ego in this project");

      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine("\n\n💁 Run ego help. to know available commands");
      console.resetColorAttributes();
      return;
    }
    console.writeLine("👻 ego already initialized in this project");
  }

  void _createActivateScript(String baseDir) {
    final activateFile = File(p.join(baseDir, "activate"));

    final String script = r"""
export _OLD_EGO_PATH="$PATH"
export PATH="$PWD/.ego/bin:$PATH"

if [ -n "$ZSH_VERSION" ] || [ -n "$BASH_VERSION" ]; then
    export _OLD_EGO_PS1="$PS1"
    export PS1="(ego) $PS1"
fi

echo "🚀 Ego environment activated!"

deactivate() {
    if [ -n "$_OLD_EGO_PATH" ] ; then
        export PATH="$_OLD_EGO_PATH"
        unset _OLD_EGO_PATH
    fi
    if [ -n "$_OLD_EGO_PS1" ] ; then
        export PS1="$_OLD_EGO_PS1"
        unset _OLD_EGO_PS1
    fi
    unset -f deactivate
    echo "✨ Ego environment deactivated."
}
""";
    activateFile.writeAsStringSync(script.trim());
  }
}
