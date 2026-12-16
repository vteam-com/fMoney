import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:money/shared/presentation/services/browser_file_model.dart';

/// Property of a file read by `readFileHandle`: its name.
const String _nameProperty = 'name';

/// Property of a file read by `readFileHandle`: its content.
const String _bytesProperty = 'bytes';

/// The picker of files the browser can write back to, when this browser can (see the File System Access functions
/// of `web/index.html`); null otherwise, as in Safari and Firefox.
BrowserFilePicker? browserFilePickerOfThisPlatform() =>
    globalContext.callMethod<JSBoolean>('canWriteBackFiles'.toJS).toDart ? _pickBrowserFile : null;

/// Lets the user pick a file with one of [extensions]; null when cancelled.
Future<BrowserFile?> _pickBrowserFile(List<String> extensions) async {
  final JSObject? handle = await _call<JSObject?>(
    'pickFileHandle',
    extensions.map((String extension) => extension.toJS).toList().toJS,
  );
  if (handle == null) {
    return null;
  }
  final JSObject? file = await _call<JSObject?>('readFileHandle', handle);
  if (file == null) {
    // removed between picking and reading
    return null;
  }
  return BrowserFile(
    name: file.getProperty<JSString>(_nameProperty.toJS).toDart,
    bytes: file.getProperty<JSUint8Array>(_bytesProperty.toJS).toDart,
    modifiedTime: () async {
      final JSNumber? milliseconds = await _call<JSNumber?>('fileHandleModified', handle);
      return milliseconds == null ? null : DateTime.fromMillisecondsSinceEpoch(milliseconds.toDartDouble.round());
    },
    requestWriteAccess: () async => (await _call<JSBoolean>('requestWriteAccess', handle)).toDart,
    write: (Uint8List bytes) => _call<JSAny?>('writeFileHandle', handle, bytes.toJS),
  );
}

/// Calls the `web/index.html` function [name] with [argument] (and [second]) and waits for its promise's value.
Future<T> _call<T extends JSAny?>(String name, JSAny? argument, [JSAny? second]) =>
    globalContext.callMethod<JSPromise<T>>(name.toJS, argument, second).toDart;
