import 'dart:io';

import 'package:dart_console/dart_console.dart';
import 'package:ego/locator/locator.dart';
import 'package:ego/utils/select_menu.dart';
import 'package:github/github.dart';
import 'package:path/path.dart' as p;

import '../cli/parser/command.dart';
import '../config/config_manager.dart';
import '../db/database_service.dart';

class AddCommand implements Command {
  final _config = ConfigManager();
  final _dbService = DatabaseService();

  @override
  Future<void> execute(List<String> args) async {
    final console = locator<Console>();

    if (args.isEmpty) {
      console.write("❌ Please provide a package name.");
      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine("\n💁 Try: ego add sharkdp/bat");
      console.resetColorAttributes();
      return;
    }

    final packageName = args.first;
    final localEgoDir = p.join(p.current, ".ego");

    if (!Directory(localEgoDir).existsSync()) {
      console.write("🚨 Project not initialized!");
      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine("\n💁 Try: ego init.");
      console.resetColorAttributes();
      return;
    }

    final slugParts = packageName.split('/');
    if (slugParts.length != 2 ||
        slugParts[0].trim().isEmpty ||
        slugParts[1].trim().isEmpty) {
      console.write("❌ Invalid package format: '$packageName'");
      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine(
        "\n💁 Please use the GitHub format: owner/repository (e.g., ego add sharkdp/bat)",
      );
      console.resetColorAttributes();
      return;
    }

    final repoOwner = slugParts[0].trim();
    final repoName = slugParts[1].trim();

    _config.init();
    _dbService.init(_config.baseDir);

    final results = _dbService.db.select(
      "SELECT version FROM packages WHERE name = ?",
      [packageName],
    );

    if (results.isNotEmpty) {
      final installedVersion = results.first["version"];
      console.setForegroundColor(ConsoleColor.brightBlue);
      console.write("$packageName $installedVersion is already installed.");
      console.resetColorAttributes();
      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine("\n\n💁 Try: ego upgrade $packageName");
      console.resetColorAttributes();
      return;
    }

    print("🔍 Fetching manifest for $packageName...");

    try {
      final github = locator<GitHub>();

      final latestRelease = await github.repositories.getLatestRelease(
        RepositorySlug(repoOwner, repoName),
      );

      final latestReleaseAssets = latestRelease.assets;
      if (latestReleaseAssets == null || latestReleaseAssets.isEmpty) {
        console.writeLine("❌ No release assets found for $packageName.");
        return;
      }

      final selectedAsset = await _promptAssetSelection(
        console,
        latestReleaseAssets,
      );
      if (selectedAsset == null) {
        console.writeLine("🛑 Installation cancelled by user.");
        return;
      }

      final downloadUrl = selectedAsset.browserDownloadUrl;
      if (downloadUrl == null || downloadUrl.isEmpty) {
        console.writeLine(
          "❌ The selected asset doesn't have a valid download URL.",
        );
        return;
      }

      final version = latestRelease.tagName ?? 'unknown';
      final archivePath = p.join(
        _config.baseDir,
        "temp_${repoName}_archive.tar.gz",
      );
      final packageStorePath = p.join(_config.storeDir, packageName);

      try {
        await _downloadFile(downloadUrl, archivePath);

        await _extractArchive(archivePath, packageStorePath);

        final actualBinaryPath = _findBinaryInDirectory(packageStorePath);
        if (actualBinaryPath == null) {
          throw Exception(
            "Binary file '$repoName' not found anywhere inside the extracted archive.",
          );
        }

        final shimPath = p.join(_config.binDir, repoName);
        await _createShim(repoName, actualBinaryPath, shimPath);

        _saveToDatabase(packageName, version, packageStorePath, shimPath);

        print("\n🎉 $packageName $version installed successfully!");
      } catch (e) {
        print("\n💥 Failed to install $packageName: $e");
      } finally {
        final tempFile = File(archivePath);
        if (tempFile.existsSync()) {
          tempFile.deleteSync();
        }
      }
    } catch (e) {
      console.writeLine("🚨 An error occurred while fetching repository: $e");
    }
    exit(0);
  }

  Future<ReleaseAsset?> _promptAssetSelection(
    Console console,
    List<ReleaseAsset> assets,
  ) async {
    if (assets.isEmpty) return null;

    final selected = await SelectMenu<ReleaseAsset>(
      console: console,
      items: assets,
      label: (a) => a.name!,
    ).show();
    return selected;
  }

  String? _findBinaryInDirectory(String path) {
    final files = Directory(path).listSync(recursive: true);

    final candidates = <File>[];

    for (final e in files) {
      if (e is! File) continue;

      final name = p.basename(e.path);

      if (name.endsWith('.so') ||
          name.endsWith('.dll') ||
          name.endsWith('.txt') ||
          name.endsWith('.md') ||
          name.endsWith('.json') ||
          name.endsWith('.yaml')) {
        continue;
      }

      if (e.statSync().mode & 0x49 != 0) {
        candidates.add(e);
      }
    }

    if (candidates.isEmpty) return null;

    candidates.sort((a, b) => b.statSync().size.compareTo(a.statSync().size));

    return candidates.first.path;
  }

  Future<void> _downloadFile(String url, String savePath) async {
    final client = HttpClient();
    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close();
    final totalSize = response.contentLength;
    int downloadedBytes = 0;

    final file = File(savePath);
    final fileSink = file.openWrite();

    locator<Console>().setForegroundColor(ConsoleColor.brightBlue);
    locator<Console>().writeLine('\r⏳ Downloading release asset...\n');
    locator<Console>().resetColorAttributes();

    await for (final chunk in response) {
      fileSink.add(chunk);
      downloadedBytes += chunk.length;
      if (totalSize > 0) {
        final progress = downloadedBytes / totalSize;
        final percentage = (progress * 100).toStringAsFixed(1);

        final barLength = 25;
        final filledLength = (progress * barLength).toInt();
        final emptyLength = barLength - filledLength;

        final filled = "█" * filledLength;
        final empty = "░" * emptyLength;

        final downloadedMB = (downloadedBytes / (1024 * 1024)).toStringAsFixed(
          2,
        );
        final totalMB = (totalSize / (1024 * 1024)).toStringAsFixed(2);

        stdout.write('\r[$filled$empty] $percentage% ($downloadedMB/$totalMB)');
      } else {
        final downloadedMB = (downloadedBytes / (1024 * 1024)).toStringAsFixed(
          2,
        );
        stdout.write('\rDownloading... $downloadedMB MB');
      }
    }
    await fileSink.close();
    client.close();
    print("\n\n✅ Download finished!");
  }

  Future<void> _extractArchive(String archive, String dst) async {
    await Directory(dst).create(recursive: true);

    ProcessResult result;

    if (archive.endsWith('.zip')) {
      result = await Process.run('unzip', ['-q', archive, '-d', dst]);
    } else {
      result = await Process.run('tar', ['-xf', archive, '-C', dst]);
    }

    if (result.exitCode != 0) {
      throw Exception(result.stderr);
    }
  }

  Future<void> _createShim(
    String name,
    String binaryPath,
    String shimPath,
  ) async {
    print("🔗 Creating shim execution script...");
    final shimFile = File(shimPath);
    final shimContent =
        '''
#!/usr/bin/env sh
exec "$binaryPath" "\$@"
'''
            .trim();

    await shimFile.writeAsString(shimContent);
    final chmodResult = await Process.run('chmod', ['+x', shimPath]);
    if (chmodResult.exitCode != 0) {
      throw Exception("Failed to make shim executable: ${chmodResult.stderr}");
    }
  }

  void _saveToDatabase(
    String name,
    String version,
    String storePath,
    String shimPath,
  ) {
    final db = _dbService.db;

    db.execute(
      '''
      INSERT OR REPLACE INTO packages (name, version, store_path)
      VALUES (?, ?, ?);
    ''',
      [name, version, storePath],
    );

    final packageId =
        db.select('SELECT id FROM packages WHERE name = ?', [name]).first['id']
            as int;
    final shimName = p.basename(shimPath);

    db.execute(
      '''
      INSERT OR REPLACE INTO shims (package_id, shim_name, shim_path)
      VALUES (?, ?, ?);
    ''',
      [packageId, shimName, shimPath],
    );
  }
}
