import 'dart:io';

import 'package:path/path.dart' as p;

class ConfigManager {
  static final ConfigManager _instance = ConfigManager._internal();
  factory ConfigManager() => _instance;
  ConfigManager._internal();

  late final String binDir;
  late final String storeDir;
  late final String baseDir;
  bool isInit = false;

  void init() {
    if (isInit) return;
    final projectRoot = p.current;

    baseDir = p.join(projectRoot, ".ego");
    storeDir = p.join(baseDir, "store");
    binDir = p.join(baseDir, "bin");

    Directory(storeDir).createSync(recursive: true);
    Directory(binDir).createSync(recursive: true);
    isInit = true;
  }
}
