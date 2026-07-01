import 'dart:io';

import 'package:dart_console/dart_console.dart';
import 'package:ego/config/config_manager.dart';
import 'package:ego/db/database_service.dart';
import 'package:ego/locator/locator.dart';
import 'package:path/path.dart' as p;

import '../cli/parser/command.dart';

class RemoveCommand implements Command {
  final _config = ConfigManager();
  final _dbService = DatabaseService();

  @override
  void execute(List<String> args) {
    final console = locator<Console>();

    if (args.isEmpty) {
      console.writeLine("🚨 No package name provided !");

      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine("\n💁 Try: remove bat.");
      console.resetColorAttributes();
      return;
    }

    final packageName = args.first;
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

    print("🔍 Checking database for $packageName...");

    final results = _dbService.db.select(
      "SELECT * FROM packages WHERE name = ?",
      [packageName],
    );

    if (results.isEmpty) {
      print("👻 $packageName is not installed in this project.");
      return;
    }

    final packageId = results.first['id'] as int;
    final packageStorePath = results.first['store_path'] as String;
    final shimPath = p.join(_config.binDir, packageName);
    try {
      print("🔗 Removing shim script...");
      final shimFile = File(shimPath);
      if (shimFile.existsSync()) {
        shimFile.deleteSync();
      }

      print("📦 Deleting package files from store...");
      final storeDir = Directory(packageStorePath);
      if (storeDir.existsSync()) {
        storeDir.deleteSync(recursive: true);
      }

      print("🧾 Cleaning up database records...");
      _removeFromDatabase(packageId);
      print("👌 $packageName has been removed successfully!");
    } catch (e) {
      print("💥 Failed to remove $packageName: $e");
    }
  }

  void _removeFromDatabase(int packageId) {
    _dbService.db.execute("DELETE FROM shims WHERE package_id = ?", [
      packageId,
    ]);
    _dbService.db.execute("DELETE FROM packages WHERE id = ?", [packageId]);
  }
}
