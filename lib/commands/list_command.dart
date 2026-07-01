import 'dart:io';
import 'package:ego/locator/locator.dart';
import 'package:ego/utils/table_printer.dart';

import '../config/config_manager.dart';
import '../db/database_service.dart';
import 'package:dart_console/dart_console.dart';
import '../cli/parser/command.dart';
import 'package:path/path.dart' as p;

class ListCommand implements Command {
  final _config = ConfigManager();
  final _dbService = DatabaseService();

  @override
  Future<void> execute(List<String> args) async {
    final console = locator<Console>();
    final tableDrawer = TablePrinter(console);

    final localEgoDir = p.join(p.current, ".ego");
    if (!Directory(localEgoDir).existsSync()) {
      console.writeLine("🚨 EGO not initialized!");

      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine("\n\n💁 Try: ego init.");
      console.resetColorAttributes();
      return;
    }
    _config.init();
    _dbService.init(_config.baseDir);

    final results = _dbService.db.select(
      "SELECT id, name, version FROM packages",
    );
    if (results.isEmpty) {
      print("👻 Nothing installed yet in this project.");
      return;
    }

    tableDrawer.printTable(
      showRowSeparators: true,
      columns: [
        TableColumn(header: "ID"),
        TableColumn(header: "Name"),
        TableColumn(header: "Version"),
      ],
      rows: results
          .map(
            (row) => <String>[
              row["id"].toString(),
              row["name"],
              row["version"].toString(),
            ],
          )
          .toList(),
    );
  }
}
