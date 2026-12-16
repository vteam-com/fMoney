import 'dart:typed_data';

import 'package:money/shared/presentation/services/browser_file_reopen_failure_enum.dart';

/// Lets the user pick a file the browser can write back to, among those with one of the given extensions (each
/// with its leading dot); resolves to null when the user cancels.
typedef BrowserFilePicker = Future<BrowserFile?> Function(List<String> extensions);

/// A remembered file reopened, or why it was not; exactly one is set.
typedef BrowserFileReopening = ({BrowserFile? file, BrowserFileReopenFailure? failure});

/// Reopens the file the browser remembers by the given name (see [BrowserFile.remember]), asking the user for
/// access when needed and `mayAsk` (only right after a click).
typedef BrowserFileReopener = Future<BrowserFileReopening> Function(String name, {required bool mayAsk});

/// A file the user opened in the browser that can be written back in place, through the File System Access API of
/// Chromium browsers on desktop.
class BrowserFile {
  /// Creates the file named [name], opened with [bytes], reached through the given functions.
  const BrowserFile({
    required this.name,
    required this.bytes,
    required this.modifiedTime,
    required this.requestWriteAccess,
    required this.write,
    required this.remember,
  });

  /// The file name, without folder: the browser never tells where the file is.
  final String name;

  /// The content of the file when it was opened.
  final Uint8List bytes;

  /// Returns when the file was last changed, or null when it no longer exists.
  final Future<DateTime?> Function() modifiedTime;

  /// Asks the user, unless already allowed, to let the page change the file; resolves to true when allowed.
  /// Call it first when handling the user's click: browsers only ask right after one.
  final Future<bool> Function() requestWriteAccess;

  /// Replaces the content of the file with the given bytes.
  final Future<void> Function(Uint8List bytes) write;

  /// Keeps the file in the browser under its [name], so the recent files reopen it after the page reloads.
  final Future<void> Function() remember;
}
