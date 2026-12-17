import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:money/data/models/enable_banking_settings_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/imports/shared/import_file_reader_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_markdown_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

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

  bool confirmed = false;
  await adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.enableBankingSettings),
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    actionButtons: <Widget>[
      MyButton(
        text: AppL10n.tr(AppTranslationKeys.continueLabel),
        onPressed: () {
          confirmed = true;
          Navigator.pop(context);
        },
        isPrimary: true,
      ),
    ],
    child: SingleChildScrollView(
      child: StatefulBuilder(
        builder: (BuildContext _, StateSetter setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SizeForPadding.normal,
          children: <Widget>[
            MyMarkdown(AppL10n.tr(AppTranslationKeys.enableBankingSettingsHelp)),
            gapNormal(),
            MyTextInput(controller: applicationId, hintText: AppL10n.tr(AppTranslationKeys.enableBankingApplicationId)),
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
            MyTextInput(controller: redirectUrl, hintText: AppL10n.tr(AppTranslationKeys.enableBankingRedirectUrl)),
            MyTextInput(controller: country, hintText: AppL10n.tr(AppTranslationKeys.enableBankingCountry)),
            MyTextInput(controller: bankName, hintText: AppL10n.tr(AppTranslationKeys.enableBankingBankName)),
          ],
        ),
      ),
    ),
  );
  if (!confirmed) {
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
