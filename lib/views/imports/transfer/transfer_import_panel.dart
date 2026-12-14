import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/imports/shared/import_form_helper.dart';
import 'package:money/views/imports/shared/import_number_input_helper.dart';
import 'package:money/views/imports/transfer/transfer_import_fields_model.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

/// use for free style text to transaction import
class ImportFieldsForTransferPanel extends StatefulWidget {
  const ImportFieldsForTransferPanel({super.key, required this.inputFields, required this.data});

  /// The data the accounts and categories are picked from.
  final Data data;
  final ImportFieldsForTransfer inputFields;
  @override
  State<ImportFieldsForTransferPanel> createState() => _ImportFieldsForTransferPanelState();
}

/// State for import fields for transfer panel.
class _ImportFieldsForTransferPanelState extends State<ImportFieldsForTransferPanel> {
  late final TextEditingController _controllerAmount = TextEditingController(
    text: widget.inputFields.amount.toString(),
  );

  late final TextEditingController _controllerDescription = TextEditingController(
    text: widget.inputFields.memo.toString(),
  );

  @override
  void initState() {
    super.initState();
    _controllerAmount.addListener(_updateInputFields);
    _controllerDescription.addListener(_updateInputFields);
  }

  @override
  void dispose() {
    _controllerAmount.dispose();
    _controllerDescription.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool validAccounts = widget.inputFields.validAccounts;

    return Center(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SizeForPadding.huge,
          children: <Widget>[
            // Title
            TextTitle.section(AppL10n.tr(AppTranslationKeys.recordATransferBetweenTwoAccounts)),

            // From Account
            buildImportAccountField(
              data: widget.data,
              title: AppL10n.tr(AppTranslationKeys.fromAccount),
              account: widget.inputFields.accountFrom,
              onChanged: (Account account) => setState(() => widget.inputFields.accountFrom = account),
            ),
            // Display balance of the account
            WidgetFromData.fromDouble(widget.inputFields.accountFrom.balance),
            gapNormal(),
            // To Account
            buildImportAccountField(
              data: widget.data,
              title: AppL10n.tr(AppTranslationKeys.toAccount),
              account: widget.inputFields.accountTo,
              onChanged: (Account account) => setState(() => widget.inputFields.accountTo = account),
            ),
            // Display balance of the account
            WidgetFromData.fromDouble(widget.inputFields.accountTo.balance),
            gapNormal(),

            if (!validAccounts)
              Text(
                AppL10n.tr(AppTranslationKeys.pleaseSelectDifferentAccounts),
                style: TextStyle(color: getColorTheme(context).error),
              ),

            if (validAccounts)
              // Date
              buildImportDateField(
                date: widget.inputFields.date,
                onChanged: (DateTime date) {
                  widget.inputFields.date = date;
                },
              ),

            if (validAccounts)
              // Category
              buildImportCategoryField(
                data: widget.data,
                category: widget.inputFields.category,
                onChanged: (Category category) {
                  widget.inputFields.category = category;
                },
              ),

            if (validAccounts)
              // Amount per unit
              MyTextInput(
                hintText: AppL10n.tr(AppTranslationKeys.amount),
                controller: _controllerAmount,
              ),

            if (validAccounts)
              // Memo description
              MyTextInput(
                hintText: AppL10n.tr(AppTranslationKeys.memo),
                controller: _controllerDescription,
              ),
          ],
        ),
      ),
    );
  }

  void _updateInputFields() {
    widget.inputFields.amount = parseImportNumberInput(_controllerAmount.text);
    widget.inputFields.memo = _controllerDescription.text;
  }
}
