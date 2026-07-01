import 'dart:io';

import 'package:dart_console/dart_console.dart';
import 'package:get_it/get_it.dart';
import 'package:github/github.dart';

final locator = GetIt.instance;
Future<void> init() async {
  locator.registerLazySingleton(() => Console());
  final github = GitHub(
    auth: Authentication.withToken(Platform.environment["GITHUB_TOKEN"]),
  );
  locator.registerLazySingleton<GitHub>(() => github);
}
