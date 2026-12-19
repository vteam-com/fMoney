import 'dart:async';

import 'package:money/data/models/account_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// Choice standing for "create a new account".
const int _newAccountId = -1;

/// Account types offered for a new account.
const List<AccountType> _newAccountTypes = <AccountType>[AccountType.asset, AccountType.loan];

/// Asks which account [count] transactions of [suggestion] go to, suggesting the matching asset or loan account or a
/// new one named after the category (added as a pending edit when chosen); returns the account, or null when the
/// user cancels. A suggestion naming its own [BookkeepingSuggestion.accounts] offers those, most used first, instead
/// of the asset and loan accounts. Accounts are listed from, and added to, [data]. The caller moves the transactions.
Future<Account?> showMoveToAccountDialog(
  BuildContext context,
  BookkeepingSuggestion suggestion,
  int count,
  DataAbstract data,
) async {
  final List<Account> accounts = suggestion.accounts.isNotEmpty
      ? suggestion.accounts
      : data.getAccounts().where((Account a) => _newAccountTypes.contains(a.fieldType.value)).toList();
  final ValueNotifier<int> accountId = ValueNotifier<int>(
    (suggestion.suggestedAccount ?? suggestion.accounts.firstOrNull)?.uniqueId ?? _newAccountId,
  );
  final ValueNotifier<AccountType> newType = ValueNotifier<AccountType>(suggestion.suggestedAccountType);
  final TextEditingController newName = TextEditingController(text: suggestion.subject);

  Account? chosen;
  await adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.assistantMoveToAccountTitle),
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    child: MoveToAccountChooser(
      question: count == 1
          ? AppL10n.tr(AppTranslationKeys.assistantMoveOneQuestion)
          : AppL10n.tr(AppTranslationKeys.assistantMoveToAccountQuestion, params: <String, String>{'count': '$count'}),
      accounts: accounts,
      accountId: accountId,
      newType: newType,
      newName: newName,
    ),
    actionButtons: <Widget>[
      MyButton(
        text: AppL10n.tr(AppTranslationKeys.apply),
        isPrimary: true,
        onPressed: () {
          final String name = newName.text.trim();
          chosen = accountId.value == _newAccountId
              ? addAccountForSuggestion(
                  data,
                  name: name.isEmpty ? suggestion.subject : name,
                  type: newType.value,
                  currency: suggestion.transactions.first.currency,
                )
              : accounts.firstWhere((Account a) => a.uniqueId == accountId.value);
          Navigator.pop(context);
        },
      ),
    ],
  );
  // The chooser disposes the choices once the dialog has fully gone
  return chosen;
}

/// Picker of the account to move transactions to: an existing asset or loan account, or a new one with its name
/// and type. It owns its choices and disposes them when it goes, after the dialog's closing animation.
class MoveToAccountChooser extends StatefulWidget {
  /// Creates the picker over [accounts]; the choices live in [accountId], [newType] and [newName], which it disposes.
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
  State<MoveToAccountChooser> createState() => _MoveToAccountChooserState();
}

/// State of [MoveToAccountChooser]: disposes its choices once the dialog has gone.
class _MoveToAccountChooserState extends State<MoveToAccountChooser> {
  @override
  void dispose() {
    widget.accountId.dispose();
    widget.newType.dispose();
    widget.newName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ValueNotifier<int> accountId = widget.accountId;
    final ValueNotifier<AccountType> newType = widget.newType;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[accountId, newType]),
      builder: (BuildContext context, Widget? _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(widget.question),
          gapHuge(),
          MyDropdown<int>(
            expand: true,
            value: accountId.value,
            items: <int, String>{
              _newAccountId: AppL10n.tr(AppTranslationKeys.assistantNewAccount),
              for (final Account account in widget.accounts) account.uniqueId: account.fieldName.value,
            },
            onChanged: (int id) => accountId.value = id,
          ),
          if (accountId.value == _newAccountId) ...<Widget>[
            gapHuge(),
            MyTextInput(controller: widget.newName, hintText: AppL10n.tr(AppTranslationKeys.assistantNewAccountName)),
            gapHuge(),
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
          gapNormal(),
          Text(
            AppL10n.tr(AppTranslationKeys.assistantSuggestionsIntro),
            style: getTextTheme(context).bodySmall,
          ),
        ],
      ),
    );
  }
}
