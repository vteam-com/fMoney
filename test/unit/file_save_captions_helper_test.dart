import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/file_save_captions_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the save commands say Save where the file is written back', () {
    expect(saveCaption(downloads: false), 'Save');
    expect(saveAsSqliteCaption(isWeb: false), 'Save As SQLite...');
    expect(saveAsCsvZipCaption(isWeb: false), 'Save As CSV-ZIP...');
    expect(unsavedChangesMessage(3, downloads: false), 'You have 3 unsaved changes. Save them before continuing?');
  });

  test('the save commands say Download on the web, where saving downloads a copy', () {
    expect(saveCaption(downloads: true), 'Download');
    expect(saveAsSqliteCaption(isWeb: true), 'Download as SQLite');
    expect(saveAsCsvZipCaption(isWeb: true), 'Download as CSV-ZIP');
    expect(
      unsavedChangesMessage(3, downloads: true),
      'You have 3 unsaved changes. Download a copy of the file with them before continuing?',
    );
  });

  test('outside the web the Save As captions default to saving', () {
    expect(saveAsSqliteCaption(), 'Save As SQLite...');
  });
}
