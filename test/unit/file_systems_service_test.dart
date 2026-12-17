import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/file_systems_service.dart';

void main() {
  test('fileExtensionOf returns the extension in lower case without its dot', () {
    expect(fileExtensionOf('/statements/Report.CSV'), 'csv');
    expect(fileExtensionOf('archive.tar.gz'), 'gz');
    expect(fileExtensionOf('README'), isEmpty);
  });

  test('getFileModifiedTime reads the time of an existing file, and null for a missing one', () async {
    final Directory folder = await Directory.systemTemp.createTemp('file_systems_service_test');
    addTearDown(() => folder.delete(recursive: true));
    final File file = await File('${folder.path}/data.txt').writeAsString('x');

    expect(await getFileModifiedTime(file.path), (await file.stat()).modified);
    expect(await getFileModifiedTime('${folder.path}/missing.txt'), isNull);
  });
}
