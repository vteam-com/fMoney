import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:money/data/models/enable_banking_settings_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/imports/shared/import_file_reader_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';
import 'package:url_launcher/url_launcher.dart';

const double _dialogWidth = 500;

/// The redirect URL suggested in the dialog's help, offered until the user saves another.
const String _defaultRedirectUrl = 'https://localhost/';

/// The Enable Banking control panel names the key file after the application ID, a UUID.
final RegExp _applicationIdFileName = RegExp(r'^([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})\.pem$');

/// Lets the user review and edit [settings]; returns true, with [settings] updated, when they continue.
///
/// Changing the application, country or bank forgets the authorized session, since it belongs to the old ones.
Future<bool> showEnableBankingSettingsDialog(BuildContext context, EnableBankingSettings settings) async {
  final TextEditingController applicationId = TextEditingController(text: settings.applicationId);
  final TextEditingController redirectUrl = TextEditingController(
    text: settings.redirectUrl.isEmpty ? _defaultRedirectUrl : settings.redirectUrl,
  );
  final TextEditingController country = TextEditingController(text: settings.country);
  final TextEditingController bankName = TextEditingController(text: settings.bankName);
  String privateKeyPem = settings.privateKeyPem;

  final bool? confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => StatefulBuilder(
      builder: (BuildContext _, StateSetter setState) => MyAlertDialog(
        title: AppL10n.tr(AppTranslationKeys.enableBankingSettings),
        actions: <Widget>[
          MyButton(
            text: AppL10n.tr(AppTranslationKeys.cancel),
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          MyButton(
            text: AppL10n.tr(AppTranslationKeys.continueLabel),
            onPressed: () => Navigator.pop(dialogContext, true),
            isPrimary: true,
          ),
        ],
        child: SizedBox(
          width: _dialogWidth,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MarkdownBody(
                  data: AppL10n.tr(AppTranslationKeys.enableBankingSettingsHelp),
                  selectable: true,
                  onTapLink: (String _, String? href, String _) {
                    if (href != null) {
                      launchUrl(Uri.parse(href));
                    }
                  },
                ),
                gapLarge(),
                _labeledInput(AppTranslationKeys.enableBankingApplicationId, applicationId),
                MyButton(
                  icon: privateKeyPem.isEmpty ? CupertinoIcons.lock_open : CupertinoIcons.lock,
                  text: AppL10n.tr(
                    privateKeyPem.isEmpty
                        ? AppTranslationKeys.enableBankingChoosePrivateKey
                        : AppTranslationKeys.enableBankingPrivateKeyLoaded,
                  ),
                  onPressed: () async {
                    final PlatformFile? file = await FilePicker.pickFile();
                    final String? path = file?.path;
                    if (path == null) {
                      return;
                    }
                    final String? pem = await readImportFileAsText(path);
                    if (pem == null) {
                      return;
                    }
                    final String? idFromFileName = _applicationIdFileName.firstMatch(file!.name)?.group(1);
                    if (idFromFileName != null && applicationId.text.trim().isEmpty) {
                      applicationId.text = idFromFileName;
                    }
                    setState(() => privateKeyPem = pem);
                  },
                ),
                gapMedium(),
                _labeledInput(AppTranslationKeys.enableBankingRedirectUrl, redirectUrl),
                _labeledInput(AppTranslationKeys.enableBankingCountry, country),
                _labeledInput(AppTranslationKeys.enableBankingBankName, bankName),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  if (confirmed != true) {
    return false;
  }

  final String newApplicationId = applicationId.text.trim();
  final String newCountry = country.text.trim().toUpperCase();
  final String newBankName = bankName.text.trim();
  if (newApplicationId != settings.applicationId ||
      newCountry != settings.country ||
      newBankName != settings.bankName ||
      privateKeyPem != settings.privateKeyPem) {
    settings.clearSession();
  }
  settings
    ..applicationId = newApplicationId
    ..privateKeyPem = privateKeyPem
    ..redirectUrl = redirectUrl.text.trim()
    ..country = newCountry
    ..bankName = newBankName;
  await settings.save();
  return true;
}

/// A text input for [controller], under the localized label [labelKey].
Widget _labeledInput(String labelKey, TextEditingController controller) => Padding(
  padding: const EdgeInsets.only(bottom: SizeForPadding.normal),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(AppL10n.tr(labelKey)),
      gapSmall(),
      MyTextInput(controller: controller),
    ],
  ),
);
