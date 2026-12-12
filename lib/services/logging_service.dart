// Lightweight internal logging service — no external dependencies.
enum LogLevel { debug, info, warning, error, off }

class LoggingService {
  static LogLevel _level = LogLevel.debug;

  static void init({LogLevel level = LogLevel.debug}) {
    _level = level;
  }

  static void _log(String tag, String msg, [Object? error, StackTrace? st]) {
    final time = DateTime.now().toIso8601String();
    print('[$tag] $time - $msg');
    if (error != null) print('Error: $error');
    if (st != null) print(st);
  }

  static void d(String msg) {
    if (_level.index <= LogLevel.debug.index) _log('DEBUG', msg);
  }

  static void i(String msg) {
    if (_level.index <= LogLevel.info.index) _log('INFO', msg);
  }

  static void w(String msg) {
    if (_level.index <= LogLevel.warning.index) _log('WARN', msg);
  }

  static void e(String msg, [Object? error, StackTrace? st]) {
    if (_level.index <= LogLevel.error.index) _log('ERROR', msg, error, st);
  }
}
