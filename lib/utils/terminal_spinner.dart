import 'dart:async';
import 'dart:io';

class TerminalSpinner {
  final String message;
  Timer? _timer;
  int _frameIndex = 0;

  final List<String> _frames = [
    '⠋',
    '⠙',
    '⠹',
    '⠸',
    '⠼',
    '⠴',
    '⠦',
    '⠧',
    '⠇',
    '⠏',
  ];

  TerminalSpinner(this.message);

  void start() {
    stdout.write('\x1B[?25l');

    _timer = Timer.periodic(Duration(milliseconds: 80), (timer) {
      stdout.write('\r\x1B[K${_frames[_frameIndex]} $message');
      _frameIndex = (_frameIndex + 1) % _frames.length;
    });
  }

  void stop({bool isSuccess = true, String? finalMessage}) {
    _timer?.cancel();

    stdout.write('\x1B[?25h');

    final prefix = isSuccess ? '✔' : '❌';
    final msg = finalMessage ?? message;

    stdout.write('\r\x1B[K$prefix $msg\n');
  }
}
