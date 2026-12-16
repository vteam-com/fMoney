import 'package:money/shared/presentation/services/browser_file_model.dart';

/// Opens files the browser can write back to (Chromium browsers on desktop), now or again after a reload.
class BrowserFileAccess {
  /// Creates the access that picks files with [pick] and reopens remembered ones with [reopen].
  const BrowserFileAccess({required this.pick, required this.reopen});

  /// Lets the user pick a file.
  final BrowserFilePicker pick;

  /// Reopens a file the browser remembers.
  final BrowserFileReopener reopen;
}
