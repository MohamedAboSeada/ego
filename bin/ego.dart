import 'package:ego/cli/dispatcher/command_dispatcher.dart';
import 'package:ego/cli/parser/command_parser.dart';
import 'package:ego/commands/commands.dart';
import 'package:ego/locator/locator.dart' as l;

Future<void> main(List<String> arguments) async {
  await l.init();

  // register commands here
  final dispatcher = CommandDispatcher()
    ..register(name: "init", command: InitCommand())
    ..register(name: "add", command: AddCommand())
    ..register(name: "list", command: ListCommand())
    ..register(name: "remove", command: RemoveCommand())
    ..register(name: "search", command: SearchCommand())
    ..register(name: "update", command: UpdateCommand());

  // parse incoming command
  final parsedCommand = CommandParser.parse(arguments);

  // dispatch command and execute it
  dispatcher.dispatch(parsedCommand.command, parsedCommand.args);
}
