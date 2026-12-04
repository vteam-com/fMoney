import 'dart:async';

import 'package:money/data/models/account_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/dialogs/dialog_button.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

/// Choice standing for "create a new account".
const int _newAccountId = -1;

/// Account types offered for a new account.
const List<AccountType> _newAccountTypes = <AccountType>[AccountType.asset, AccountType.loan];

/// Asks which account the transactions of [suggestion] go to, suggesting the matching asset or loan account or a
/// new one named after the category, then turns them into transfers to it as pending edits.
void showMoveToAccountDialog(BuildContext context, BookkeepingSuggestion suggestion) {
  final List<Account> accounts = Data().accounts
      .iterableList()
      .where((Account a) => _newAccountTypes.contains(a.fieldType.value))
      .toList();
  final ValueNotifier<int> accountId = ValueNotifier<int>(suggestion.suggestedAccount?.uniqueId ?? _newAccountId);
  final ValueNotifier<AccountType> newType = ValueNotifier<AccountType>(suggestion.suggestedAccountType);
  final TextEditingController newName = TextEditingController(text: suggestion.subject);

  final Future<void> closed = adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.assistantMoveToAccount),
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    child: MoveToAccountChooser(
      question: AppL10n.tr(
        AppTranslationKeys.assistantMoveToAccountQuestion,
        params: <String, String>{'count': '${suggestion.transactions.length}'},
      ),
      accounts: accounts,
      accountId: accountId,
      newType: newType,
      newName: newName,
    ),
    actionButtons: <Widget>[
      DialogActionButton(
        text: AppL10n.tr(AppTranslationKeys.apply),
        isPrimary: true,
        onPressed: () {
          final String name = newName.text.trim();
          final Account account = accountId.value == _newAccountId
              ? addAccountForSuggestion(
                  name: name.isEmpty ? suggestion.subject : name,
                  type: newType.value,
                  currency: suggestion.transactions.first.currency,
                )
              : accounts.firstWhere((Account a) => a.uniqueId == accountId.value);
          moveTransactionsToAccount(suggestion.transactions, account);
          Navigator.pop(context);
        },
      ),
    ],
  );
  unawaited(
    closed.whenComplete(() {
      accountId.dispose();
      newType.dispose();
      newName.dispose();
    }),
  );
}

/// Picker of the account to move transactions to: an existing asset or loan account, or a new one with its name
/// and type.
class MoveToAccountChooser extends StatelessWidget {
  /// Creates the picker over [accounts]; the choices live in [accountId], [newType] and [newName].
  const MoveToAccountChooser({
    super.key,
    required this.question,
    required this.accounts,
    required this.accountId,
    required this.newType,
    required this.newName,
  });

  /// Chosen account id, or -1 for a new account.
  final ValueNotifier<int> accountId;

  /// Existing accounts offered.
  final List<Account> accounts;

  /// Name of the new account.
  final TextEditingController newName;

  /// Type of the new account.
  final ValueNotifier<AccountType> newType;

  /// What the dialog does.
  final String question;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[accountId, newType]),
      builder: (BuildContext context, Widget? _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(question),
          gapLarge(),
          DropdownButton<int>(
            value: accountId.value,
            isExpanded: true,
            items: <DropdownMenuItem<int>>[
              DropdownMenuItem<int>(
                value: _newAccountId,
                child: Text(AppL10n.tr(AppTranslationKeys.assistantNewAccount)),
              ),
              for (final Account account in accounts)
                DropdownMenuItem<int>(
                  value: account.uniqueId,
                  child: Text(account.fieldName.value),
                ),
            ],
            onChanged: (int? id) => accountId.value = id ?? _newAccountId,
          ),
          if (accountId.value == _newAccountId) ...<Widget>[
            gapLarge(),
            TextField(
              controller: newName,
              decoration: InputDecoration(labelText: AppL10n.tr(AppTranslationKeys.assistantNewAccountName)),
            ),
            gapLarge(),
            mySegmentSelector(
              context: context,
              segments: <ButtonSegment<int>>[
                for (final AccountType type in _newAccountTypes)
                  ButtonSegment<int>(value: type.index, label: Text(getTypeAsText(type))),
              ],
              selectedId: newType.value.index,
              onSelectionChanged: (int index) => newType.value = AccountType.values[index],
            ),
          ],
          gap(SizeForPadding.normal),
          Text(
            AppL10n.tr(AppTranslationKeys.assistantSuggestionsIntro),
            style: getTextTheme(context).bodySmall,
          ),
        ],
      ),
    );
  }
}
