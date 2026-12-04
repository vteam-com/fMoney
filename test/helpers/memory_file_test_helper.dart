import 'dart:io';
import 'dart:typed_data';

/// An in-memory stand-in for [File] that only supports [readAsBytes], so widget tests
/// can read import files without real I/O, which never completes under the fake clock.
class _MemoryFile implements File {
  /// Creates a file at [path] holding [_bytes], or a missing file when [_bytes] is null.
  _MemoryFile(this.path, this._bytes);

  @override
  final String path;

  /// The file content, or null when no file exists at [path].
  final List<int>? _bytes;

  @override
  Future<Uint8List> readAsBytes() {
    final List<int>? bytes = _bytes;
    if (bytes == null) {
      return Future<Uint8List>.error(FileSystemException('Cannot open file', path));
    }
    return Future<Uint8List>.value(Uint8List.fromList(bytes));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Runs [body] in a zone where `File(path)` reads its bytes from [files];
/// paths missing from [files] fail to read like a missing file.
R runWithMemoryFiles<R>(Map<String, List<int>> files, R Function() body) =>
    IOOverrides.runZoned<R>(body, createFile: (String path) => _MemoryFile(path, files[path]));
