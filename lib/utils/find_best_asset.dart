import 'dart:io';
import 'package:github/github.dart';

String? findBestAsset(List<ReleaseAsset>? assets) {
  final osRegex = Platform.isLinux
      ? RegExp(r'linux|musl|gnu|ubuntu')
      : RegExp(r'macos|darwin|apple|osx');

  final forbiddenRegex = Platform.isLinux
      ? RegExp(r'win|exe|mac|apple|arm|386')
      : RegExp(r'win|exe|linux|arm|386');

  final archRegex = RegExp(r'x86_64|amd64|x64');
  if (assets != null) {
    for (final asset in assets) {
      final name = asset.name?.toLowerCase() ?? '';

      final isArchive =
          name.endsWith('.tar.gz') ||
          name.endsWith('.tgz') ||
          name.endsWith('.zip');

      if (osRegex.hasMatch(name) &&
          archRegex.hasMatch(name) &&
          !forbiddenRegex.hasMatch(name) &&
          isArchive) {
        return asset.browserDownloadUrl;
      }
    }
  }

  return null;
}
