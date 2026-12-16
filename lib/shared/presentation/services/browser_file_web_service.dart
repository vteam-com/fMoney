import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:money/shared/presentation/services/browser_file_access_model.dart';
import 'package:money/shared/presentation/services/browser_file_model.dart';
import 'package:money/shared/presentation/services/browser_file_reopen_failure_enum.dart';

/// Property of a file read by `readFileHandle`: its name.
const String _nameProperty = 'name';

/// Property of a file read by `readFileHandle`: its content.
const String _bytesProperty = 'bytes';

/// The access to files the browser can write back to, when this browser can (see the File System Access functions
/// of `web/index.html`); null otherwise, as in Safari and Firefox.
BrowserFileAccess? browserFileAccessOfThisPlatform() =>
    globalContext.callMethod<JSBoolean>('canWriteBackFiles'.toJS).toDart
    ? const BrowserFileAccess(pick: _pickBrowserFile, reopen: _reopenBrowserFile)
    : null;

/// Lets the user pick a file with one of [extensions]; null when cancelled.
Future<BrowserFile?> _pickBrowserFile(List<String> extensions) async {
  final JSObject? handle = await _call<JSObject?>(
    'pickFileHandle',
    extensions.map((String extension) => extension.toJS).toList().toJS,
  );
  return handle == null ? null : _browserFileOf(handle);
}

/// Reopens the file remembered as [name], asking for access when needed and [mayAsk].
Future<BrowserFileReopening> _reopenBrowserFile(String name, {required bool mayAsk}) async {
  final JSAny? result = await _call<JSAny?>('reopenFileHandle', name.toJS, mayAsk.toJS);
  if (result.isA<JSString>()) {
    // the reason it did not reopen, named as the enum value
    return (file: null, failure: BrowserFileReopenFailure.values.byName((result as JSString).toDart));
  }
  final BrowserFile? file = await _browserFileOf(result! as JSObject);
  return file == null ? (file: null, failure: BrowserFileReopenFailure.missing) : (file: file, failure: null);
}

/// Reads the file of [handle]; null when it no longer exists.
Future<BrowserFile?> _browserFileOf(JSObject handle) async {
  final JSObject? file = await _call<JSObject?>('readFileHandle', handle);
  if (file == null) {
    return null;
  }
  final String name = file.getProperty<JSString>(_nameProperty.toJS).toDart;
  return BrowserFile(
    name: name,
    bytes: file.getProperty<JSUint8Array>(_bytesProperty.toJS).toDart,
    modifiedTime: () async {
      final JSNumber? milliseconds = await _call<JSNumber?>('fileHandleModified', handle);
      return milliseconds == null ? null : DateTime.fromMillisecondsSinceEpoch(milliseconds.toDartDouble.round());
    },
    requestWriteAccess: () async => (await _call<JSBoolean>('requestWriteAccess', handle)).toDart,
    write: (Uint8List bytes) => _call<JSAny?>('writeFileHandle', handle, bytes.toJS),
    remember: () => _call<JSAny?>('rememberFileHandle', name.toJS, handle),
  );
}

/// Calls the `web/index.html` function [name] with [argument] (and [second]) and waits for its promise's value.
Future<T> _call<T extends JSAny?>(String name, JSAny? argument, [JSAny? second]) =>
    globalContext.callMethod<JSPromise<T>>(name.toJS, argument, second).toDart;
