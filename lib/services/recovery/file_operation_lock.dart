import 'dart:async';

/// One-at-a-time gate for operations that move, rewrite or delete FlowSafe's
/// database files: opening the database at startup, recovery, and Delete All
/// Data. Without it, a second tap or a retry could start while the first
/// operation is half-way through its files.
///
/// Not re-entrant: an operation that already holds the gate must not call
/// something that waits for it again.
class FileOperationLock {
  FileOperationLock._();

  static Future<void> _tail = Future<void>.value();

  static Future<T> run<T>(Future<T> Function() action) {
    final done = Completer<void>();
    final previous = _tail;
    _tail = done.future;
    return previous.then((_) => action()).whenComplete(done.complete);
  }
}
