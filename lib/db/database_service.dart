import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Database get db {
    if (_db == null) {
      throw Exception("🚨 Database not initialized! Run init() first");
    }
    return _db!;
  }

  void init(String baseDir) {
    if (_db != null) return;
    final dbPath = p.join(baseDir, "ego.db");
    _db = sqlite3.open(dbPath);
    createTables();
  }

  void createTables() {
    _db!.execute('''
      CREATE TABLE IF NOT EXISTS packages (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          version TEXT NOT NULL,
          description TEXT,
          store_path TEXT NOT NULL,
          installed_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    ''');

    _db!.execute('''
      CREATE TABLE IF NOT EXISTS shims (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          package_id INTEGER NOT NULL,
          shim_name TEXT NOT NULL UNIQUE,
          shim_path TEXT NOT NULL,
          FOREIGN KEY (package_id) REFERENCES packages(id) ON DELETE CASCADE
      );
    ''');
  }

  void close() => _db!.close();
}
