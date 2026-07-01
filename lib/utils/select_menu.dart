import 'dart:io';

import 'package:dart_console/dart_console.dart';

class SelectMenu<T> {
  final Console console;
  final List<T> items;
  final String Function(T item) label;
  final int windowSize;
  late final int _renderStartLine;
  bool _mounted = false;

  void mount() {
    if (_mounted) return;

    _renderStartLine = console.cursorPosition!.row;

    for (int i = 0; i < windowSize + 8; i++) {
      console.writeLine('');
    }

    _mounted = true;
  }

  SelectMenu({
    required this.console,
    required this.items,
    required this.label,
    this.windowSize = 5,
  });

  Future<T?> show() async {
    if (items.isEmpty) return null;

    int selected = 0;
    int offset = 0;

    void updateWindow() {
      if (selected < offset) {
        offset = selected;
      }

      if (selected >= offset + windowSize) {
        offset = selected - windowSize + 1;
      }

      offset = offset.clamp(
        0,
        (items.length - windowSize).clamp(0, items.length),
      );
    }

    void render() {
      mount();

      final visible = (items.length - offset).clamp(0, windowSize);

      console.cursorPosition = Coordinate(0, _renderStartLine);

      final totalLines = windowSize + 8;

      for (int i = 0; i < totalLines; i++) {
        stdout.write('\r');
        stdout.write(' ' * (console.windowWidth - 1));

        if (i < totalLines - 1) {
          stdout.write('\n');
        }
      }

      console.cursorPosition = Coordinate(0, _renderStartLine);

      console.writeAligned(
        '📦 Select asset (${selected + 1}/${items.length})',
        30,
        .left,
      );

      console.writeLine('');

      for (int i = 0; i < windowSize; i++) {
        final idx = offset + i;

        if (idx >= items.length) {
          console.writeLine('');
          continue;
        }

        final active = idx == selected;

        if (active) {
          console.setForegroundColor(ConsoleColor.brightCyan);
        }

        var text = label(items[idx]);

        final max = console.windowWidth - 5;

        if (text.length > max) {
          text = '${text.substring(0, max - 3)}...';
        }

        console.writeLine('${active ? "❯" : " "} $text');

        console.resetColorAttributes();
      }

      console.writeLine('');

      if (offset > 0) {
        console.writeLine('↑ more');
      }

      if (offset + visible < items.length) {
        console.writeLine('↓ more');
      }

      console.setForegroundColor(ConsoleColor.brightBlack);

      console.writeLine('Enter Select • Esc Exit');

      console.resetColorAttributes();

      // رجع المؤشر تحت المينيو
      console.cursorPosition = Coordinate(0, _renderStartLine + totalLines);
    }

    updateWindow();
    render();

    console.hideCursor();

    try {
      while (true) {
        final key = console.readKey();

        // ESC
        if (key.controlChar == ControlCharacter.unknown && key.char.isEmpty) {
          return null;
        }

        switch (key.controlChar) {
          case ControlCharacter.arrowUp:
            if (selected > 0) {
              selected--;
              updateWindow();
              render();
            }
            break;

          case ControlCharacter.arrowDown:
            if (selected < items.length - 1) {
              selected++;
              updateWindow();
              render();
            }
            break;

          case ControlCharacter.enter:
            return items[selected];

          default:
            break;
        }
      }
    } finally {
      dispose();
      console.writeLine('');
      console.showCursor();
    }
  }

  void dispose() {
    if (!_mounted) return;

    final totalLines = windowSize + 8;

    console.cursorPosition = Coordinate(0, _renderStartLine);

    for (int i = 0; i < totalLines; i++) {
      stdout.write('\r');

      stdout.write(' ' * (console.windowWidth - 1));

      if (i < totalLines - 1) {
        stdout.write('\n');
      }
    }

    console.cursorPosition = Coordinate(0, _renderStartLine);

    _mounted = false;
  }
}
