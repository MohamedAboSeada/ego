import 'package:dart_console/dart_console.dart';

enum ItemAlignment { left, center, right }

class TableColumn {
  final String header;
  final ItemAlignment alignment;

  TableColumn({required this.header, this.alignment = ItemAlignment.left});
}

class TablePrinter {
  final Console console;

  static const String _doubleHorizontal = '═';
  static const String _doubleVertical = '║';
  static const String _topLeft = '╔';
  static const String _topRight = '╗';
  static const String _bottomLeft = '╚';
  static const String _bottomRight = '╝';
  static const String _midLeft = '╟';
  static const String _midRight = '╢';
  static const String _topT = '╦';
  static const String _bottomT = '╩';
  static const String _cross = '╬';

  TablePrinter(this.console);

  void printTable({
    required List<TableColumn> columns,
    required List<List<String>> rows,
    String? title,
    bool showRowSeparators = false,
  }) {
    if (columns.isEmpty) return;

    // 1. فلترة وتطهير البيانات من أي صفوف فارغة تماماً جاية بالخطأ
    final cleanRows = rows
        .where((row) => row.any((cell) => cell.trim().isNotEmpty))
        .toList();

    final int terminalWidth = console.windowWidth;
    final int administrativeWidth = columns.length + 1;
    final int maxAvailableForData = terminalWidth - administrativeWidth - 2;

    // حساب العرض الديناميكي بناءً على البيانات النظيفة فقط
    List<int> colWidths = List.generate(columns.length, (i) {
      int maxLen = columns[i].header.length;
      for (var row in cleanRows) {
        if (i < row.length) {
          if (row[i].length > maxLen) maxLen = row[i].length;
        }
      }
      return maxLen + 2;
    });

    int totalWidthNeeded = colWidths.reduce((a, b) => a + b);
    if (totalWidthNeeded > maxAvailableForData) {
      double scaleFactor = maxAvailableForData / totalWidthNeeded;
      for (int i = 0; i < colWidths.length; i++) {
        colWidths[i] = (colWidths[i] * scaleFactor).toInt().clamp(
          10,
          maxAvailableForData,
        );
      }

      int currentTotal = colWidths.reduce((a, b) => a + b);
      while (currentTotal > maxAvailableForData) {
        int largestIdx = 0;
        for (int i = 1; i < colWidths.length; i++) {
          if (colWidths[i] > colWidths[largestIdx]) largestIdx = i;
        }
        if (colWidths[largestIdx] <= 10) break;
        colWidths[largestIdx]--;
        currentTotal--;
      }
    }

    final int totalInteriorWidth =
        colWidths.reduce((a, b) => a + b) + (columns.length - 1);

    void writeBorderLine(String line) {
      console.setForegroundColor(ConsoleColor.brightBlack);
      console.write(line);
      console.write('\n');
      console.resetColorAttributes();
    }

    // 2. طباعة العنوان
    if (title != null && title.isNotEmpty) {
      writeBorderLine(
        _topLeft + (_doubleHorizontal * totalInteriorWidth) + _topRight,
      );

      console.setForegroundColor(ConsoleColor.brightBlack);
      console.write(_doubleVertical);
      console.resetColorAttributes();

      console.write(
        _formatCell(" $title ", totalInteriorWidth, ItemAlignment.center),
      );

      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine(_doubleVertical);
      console.resetColorAttributes();

      final captionBottom =
          _midLeft +
          colWidths.map((w) => _doubleHorizontal * w).join(_topT) +
          _midRight;
      writeBorderLine(captionBottom);
    } else {
      final topBorder =
          _topLeft +
          colWidths.map((w) => _doubleHorizontal * w).join(_topT) +
          _topRight;
      writeBorderLine(topBorder);
    }

    // 3. طباعة الهيدر
    final List<String> headers = columns.map((c) => c.header).toList();
    _printRow(headers, columns, colWidths);

    final headerBottom =
        _midLeft +
        colWidths.map((w) => _doubleHorizontal * w).join(_cross) +
        _midRight;
    writeBorderLine(headerBottom);

    // 4. طباعة صفوف البيانات المتلاحمة (بدون فواصل داخلية تسبب فراغات)
    if (cleanRows.isEmpty) {
      console.setForegroundColor(ConsoleColor.brightBlack);
      console.write(_doubleVertical);
      console.resetColorAttributes();

      console.write(
        _formatCell(
          "No data available",
          totalInteriorWidth,
          ItemAlignment.center,
        ),
      );

      console.setForegroundColor(ConsoleColor.brightBlack);
      console.writeLine(_doubleVertical);
      console.resetColorAttributes();
    } else {
      for (int i = 0; i < cleanRows.length; i++) {
        _printRow(cleanRows[i], columns, colWidths);

        if (showRowSeparators && i < cleanRows.length - 1) {
          final rowSeparator =
              _midLeft +
              colWidths.map((w) => _doubleHorizontal * w).join(_cross) +
              _midRight;

          writeBorderLine(rowSeparator);
        }
      }
    }

    final bottomBorder =
        _bottomLeft +
        colWidths.map((w) => _doubleHorizontal * w).join(_bottomT) +
        _bottomRight;
    writeBorderLine(bottomBorder);
  }

  void _printRow(
    List<String> cells,
    List<TableColumn> columns,
    List<int> colWidths,
  ) {
    console.setForegroundColor(ConsoleColor.brightBlack);
    console.write(_doubleVertical);
    console.resetColorAttributes();

    for (int i = 0; i < columns.length; i++) {
      final cellText = (i < cells.length ? cells[i] : '')
          .replaceAll('\n', ' ')
          .replaceAll('\r', '');

      console.write(_formatCell(cellText, colWidths[i], columns[i].alignment));

      if (i < columns.length - 1) {
        console.setForegroundColor(ConsoleColor.brightBlack);
        console.write(_doubleVertical);
        console.resetColorAttributes();
      }
    }

    console.setForegroundColor(ConsoleColor.brightBlack);
    console.write(_doubleVertical);
    console.resetColorAttributes();

    console.write('\n');
  }

  String _formatCell(String text, int width, ItemAlignment alignment) {
    if (text.isEmpty) return ' ' * width;

    if (text.length > width) {
      text = width > 3
          ? '${text.substring(0, width - 3)}...'
          : text.substring(0, width);
    }

    switch (alignment) {
      case ItemAlignment.center:
        final totalPadding = width - text.length;
        final leftPadding = totalPadding ~/ 2;
        final rightPadding = totalPadding - leftPadding;
        return '${' ' * leftPadding}$text${' ' * rightPadding}';
      case ItemAlignment.right:
        if (text.length < width) {
          return '${text.padLeft(width - 1)} ';
        }
        return text.padLeft(width);
      case ItemAlignment.left:
        if (text.length < width) {
          return ' ${text.padRight(width - 1)}';
        }
        return text.padRight(width);
    }
  }
}
