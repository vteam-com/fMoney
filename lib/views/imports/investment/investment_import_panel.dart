import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_import_fields_helper.dart';
import 'package:money/views/imports/shared/import_form_helper.dart';
import 'package:money/views/imports/shared/import_number_input_helper.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/pickers/picker_investment_type.dart';
import 'package:money/widgets/pure/form_field_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// use for free style text to transaction import
class ImportInvestmentPanel extends StatefulWidget {
  const ImportInvestmentPanel({super.key, required this.inputFields, required this.data});

  /// The data the account and category are picked from.
  final Data data;
  final InvestmentImportFields inputFields;
  @override
  State<ImportInvestmentPanel> createState() => _ImportInvestmentPanelState();
}

class _ImportInvestmentPanelState extends State<ImportInvestmentPanel> {
  late final TextEditingController _controllerAmount = TextEditingController(
    text: widget.inputFields.amountPerUnit.toString(),
  );

  late final TextEditingController _controllerDescription = TextEditingController(
    text: widget.inputFields.description.toString(),
  );

  late final TextEditingController _controllerSymbol = TextEditingController(
    text: widget.inputFields.symbol.toString(),
  );

  late final TextEditingController _controllerTransactionAmount = TextEditingController(
    text: widget.inputFields.transactionAmount.toString(),
  );

  late final TextEditingController _controllerUnites = TextEditingController(
    text: widget.inputFields.units.toString(),
  );

  @override
  void initState() {
    super.initState();
    _controllerSymbol.addListener(_updateInputFields);
    _controllerUnites.addListener(_updateInputFields);
    _controllerAmount.addListener(_updateInputFields);
    _controllerTransactionAmount.addListener(_updateInputFields);
    _controllerDescription.addListener(_updateInputFields);
  }

  @override
  void dispose() {
    _controllerSymbol.dispose();
    _controllerUnites.dispose();
    _controllerAmount.dispose();
    _controllerTransactionAmount.dispose();
    _controllerDescription.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SizeForPadding.huge,
          children: <Widget>[
            // Title
            TextTitle.section(AppL10n.tr(AppTranslationKeys.addInvestmentTransaction)),

            // Account
            buildImportAccountField(
              data: widget.data,
              title: AppL10n.tr(AppTranslationKeys.toAccount),
              account: widget.inputFields.account,
              onChanged: (Account account) => setState(() => widget.inputFields.account = account),
            ),

            // Date
            buildImportDateField(
              date: widget.inputFields.date,
              onChanged: (DateTime date) {
                widget.inputFields.date = date;
              },
            ),

            // Investment Type
            myFormField(
              title: AppL10n.tr(AppTranslationKeys.investmentType),
              child: pickerInvestmentType(
                itemSelected: widget.inputFields.investmentType,
                onSelected: (InvestmentType newSelection) {
                  widget.inputFields.investmentType = newSelection;
                },
              ),
            ),

            // Investment Category
            buildImportCategoryField(
              data: widget.data,
              category: widget.inputFields.category,
              onChanged: (Category category) {
                widget.inputFields.category = category;
              },
            ),

            // Symbol
            MyTextInput(
              hintText: AppL10n.tr(AppTranslationKeys.symbol),
              controller: _controllerSymbol,
            ),

            // Units
            MyTextInput(
              hintText: AppL10n.tr(AppTranslationKeys.units),
              controller: _controllerUnites,
            ),

            // Amount per unit
            MyTextInput(
              hintText: AppL10n.tr(AppTranslationKeys.amountPerUnit),
              controller: _controllerAmount,
            ),

            // Transaction Amount
            MyTextInput(
              hintText: AppL10n.tr(AppTranslationKeys.totalTransactionAmount),
              controller: _controllerTransactionAmount,
            ),

            // Description
            MyTextInput(
              hintText: AppL10n.tr(AppTranslationKeys.description),
              controller: _controllerDescription,
            ),
          ],
        ),
      ),
    );
  }

  /// Updates the bound input fields model from the current text controller values.
  void _updateInputFields() {
    widget.inputFields.symbol = _controllerSymbol.text;
    widget.inputFields.units = parseImportNumberInput(_controllerUnites.text);
    widget.inputFields.amountPerUnit = parseImportNumberInput(_controllerAmount.text);
    widget.inputFields.transactionAmount = parseImportNumberInput(_controllerTransactionAmount.text);
    widget.inputFields.description = _controllerDescription.text;
  }
}
