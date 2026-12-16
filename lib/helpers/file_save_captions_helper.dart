import 'package:flutter/foundation.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';

// On the web the file cannot be written back: saving downloads a new copy of it, so the commands say "Download".

/// The caption of the Save command: "Download" on the web ([isWeb]).
String saveCaption({bool isWeb = kIsWeb}) => AppL10n.tr(isWeb ? AppTranslationKeys.download : AppTranslationKeys.save);

/// The caption of the Save As SQLite command: "Download as SQLite" on the web ([isWeb]).
String saveAsSqliteCaption({bool isWeb = kIsWeb}) =>
    AppL10n.tr(isWeb ? AppTranslationKeys.downloadAsSqlite : AppTranslationKeys.saveAsSqlite);

/// The caption of the Save As CSV-ZIP command: "Download as CSV-ZIP" on the web ([isWeb]).
String saveAsCsvZipCaption({bool isWeb = kIsWeb}) =>
    AppL10n.tr(isWeb ? AppTranslationKeys.downloadAsCsvZip : AppTranslationKeys.saveAsCsvZip);

/// Asks whether to save the [count] unsaved changes first, or on the web ([isWeb]) to download a copy with them.
String unsavedChangesMessage(int count, {bool isWeb = kIsWeb}) => AppL10n.tr(
  isWeb ? AppTranslationKeys.unsavedChangesDownloadMessage : AppTranslationKeys.unsavedChangesMessage,
  params: <String, String>{'count': '$count'},
);
