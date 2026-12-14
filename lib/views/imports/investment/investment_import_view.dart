import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/investment_import_fields_helper.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/helpers/account_selection_helper.dart';
import 'package:money/views/imports/investment/investment_import_panel.dart';
import 'package:money/views/imports/shared/data_import_view.dart';
import 'package:money/views/imports/shared/import_form_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

/// Shows dialog for importing investment transactions into [data].
void showImportInvestment({required Data data, InvestmentImportFields? inputData}) {
  inputData ??= InvestmentImportFields(
    account: getMostRecentlySelectedAccount(),
    date: DateTime.now(),
    investmentType: InvestmentType.buy,
    category: data.categories.investmentOther,
    symbol: '',
    units: 1,
    amountPerUnit: 0,
    transactionAmount: 0,
    description: '',
  );

  final BuildContext context = AppRouter.context!;
  showImportFormDialog(
    context: context,
    panel: ImportInvestmentPanel(inputFields: inputData, data: data),
    actionButtons: _buildInvestmentActionButtons(inputData, context, data),
  );
}

/// Builds action buttons for investment import dialog, adding the investment to [data].
List<Widget> _buildInvestmentActionButtons(
  InvestmentImportFields inputData,
  BuildContext context,
  Data data,
) {
  final List<Widget> actionButtons = <Widget>[
    // Button - Import
    MyButton(
      text: AppL10n.tr(AppTranslationKeys.addInvestment),
      onPressed: () {
        // Import
        if (inputData.units.isNaN || inputData.amountPerUnit.isNaN || inputData.transactionAmount.isNaN) {
          SnackBarService.displayWarning(
            autoDismiss: true,
            message: AppL10n.tr(AppTranslationKeys.importInvalidNumberEntered),
          );
          return;
        }

        final Security security = data.securities.getOrCreate(
          inputData.symbol,
        );

        // add the Transaction to the Transaction list
        final Payee payee = data.aliases.findOrCreateNewPayee(
          security.fieldSymbol.value,
          fireNotification: false,
        )!;

        final Transaction newTransaction = Transaction(date: inputData.date);
        newTransaction.fieldAccountId.value = inputData.account.uniqueId;
        newTransaction.fieldPayee.value = payee.uniqueId;
        newTransaction.fieldMemo.value = inputData.description;
        newTransaction.fieldCategoryId.value = inputData.category.uniqueId;
        newTransaction.fieldAmount.value.setAmount(
          inputData.transactionAmount.toDouble(),
        );

        data.transactions.appendNewMoneyObject(
          newTransaction,
          fireNotification: false,
        );

        // add the Investment transaction to the Investment list
        final Investment investmentToBeAdded = Investment(
          id: -1,
          security: security.fieldId.value,
          units: inputData.units,
          unitPrice: inputData.amountPerUnit,
          investmentType: inputData.investmentType.index,
          tradeType: fromInvestmentType(inputData.investmentType).index,
          data: data,
        );

        // Investment are linked to transactions by the uniqueId
        appendInvestmentForTransaction(investmentToBeAdded, newTransaction, data);

        // update the app
        data.updateAll();
        Navigator.of(context).pop(false);
      },
      isPrimary: true,
    ),
  ];
  return actionButtons;
}
