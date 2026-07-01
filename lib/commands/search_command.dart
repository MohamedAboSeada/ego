import 'dart:io';

import 'package:dart_console/dart_console.dart';
import 'package:ego/locator/locator.dart';
import 'package:ego/utils/table_printer.dart';
import 'package:ego/utils/terminal_spinner.dart';
import 'package:github/github.dart';

import '../cli/parser/command.dart';

class SearchCommand implements Command {
  @override
  Future<void> execute(List<String> args) async {
    final console = locator<Console>();
    final tableDrawer = TablePrinter(console);

    if (args.isEmpty) {
      console.writeLine("🚫 no query provided.");
      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine("\n💁 Try: ego search bat");
      console.resetColorAttributes();
      return;
    }

    final query = args.join(' ');

    if (query.length > 256) {
      console.writeLine("❌ Search query is too long (Max 256 characters).");
      return;
    }
    final spinner = TerminalSpinner("Searching GitHub via SDK for '$query'...");
    spinner.start();

    try {
      final github = GitHub(
        auth: Authentication.withToken(Platform.environment["GITHUB_TOKEN"]),
      );

      final reposStream = github.search.repositories(query);
      final List<Repository> items = await reposStream.take(10).toList();

      spinner.stop(
        isSuccess: true,
        finalMessage: "Fetched ${items.length} packages successfully!",
      );

      if (items.isEmpty) {
        console.writeLine("👻 No packages found matching '$query'.");
        return;
      }

      tableDrawer.printTable(
        columns: [
          TableColumn(header: "author/name"),
          TableColumn(header: "description"),
        ],
        rows: items
            .map(
              (repo) => <String>[
                "${repo.owner?.login}/${repo.name}",
                repo.description,
              ],
            )
            .toList(),
      );

      exit(0);
    } catch (e) {
      console.writeLine("🚨 An error occurred while searching: $e");
      spinner.stop(isSuccess: false, finalMessage: "Failed to search.");
    }
  }
}
