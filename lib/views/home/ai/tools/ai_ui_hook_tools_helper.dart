// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/ai_chat_action_model.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Argument: button text.
const String _argLabel = 'label';

/// Argument: which view to open.
const String _argView = 'view';

/// Argument: id of the row to select.
const String _argSelectId = 'select_id';

/// Argument: show exactly these transactions.
const String _argTransactionIds = 'transaction_ids';

/// Argument: show the transactions the last search or find tool found.
const String _argLastFound = 'last_found';

/// Year before any transaction, starting a date range the model left open.
const int _earliestYear = 1900;

/// Year after any transaction, ending a date range the model left open.
const int _latestYear = 2100;

/// Start of a date range left open by the model.
final DateTime _earliestDate = DateTime(_earliestYear);

/// End of a date range left open by the model.
final DateTime _latestDate = DateTime(_latestYear);

/// The views the model may offer to open, by the name it uses.
const Map<String, ViewId> _viewsByName = <String, ViewId>{
  'cashflow': ViewId.viewCashFlow,
  'events': ViewId.viewEvents,
  'accounts': ViewId.viewAccounts,
  'categories': ViewId.viewCategories,
  'payees': ViewId.viewPayees,
  'aliases': ViewId.viewAliases,
  'transactions': ViewId.viewTransactions,
  'transfers': ViewId.viewTransfers,
  'investments': ViewId.viewInvestments,
  'stocks': ViewId.viewStocks,
  'rentals': ViewId.viewRentals,
};

/// What the tools tell the model after adding a button.
const String _buttonAddedNote =
    'A button with this label was added under your answer; the user clicks it to open the view. '
    'Mention it in your answer.';

/// Returns the UI hook tools, which add to [actions] buttons that open a view of the app from the
/// answer. They never navigate on their own: the user decides whether to click. Filters are checked against [data].
List<AiTool> aiUiHookTools(Data data, List<AiChatAction> actions, [AiFoundTransactions? found]) => <AiTool>[
  AiTool(
    name: 'show_transactions',
    description:
        'Adds a button under your answer that opens the Transactions view filtered to these accounts, '
        'categories, dates and text, or to exactly the transactions of transaction_ids, so the user can review or '
        'edit the rows there. Prefer it to listing many rows in your answer.',
    parameters: <String, Map<String, Object>>{
      _argLabel: aiStringParam('Short button text saying what will be shown, e.g. "Condo transfers 2014".'),
      aiArgAccountIds: AiTransactionQuery.parameters[aiArgAccountIds]!,
      aiArgCategory: AiTransactionQuery.parameters[aiArgCategory]!,
      aiArgDateFrom: AiTransactionQuery.parameters[aiArgDateFrom]!,
      aiArgDateTo: AiTransactionQuery.parameters[aiArgDateTo]!,
      aiArgText: aiStringParam(
        'Words written in the transactions themselves (payee, memo...), never a label or a group name.',
      ),
      _argLastFound: aiBoolParam(
        'true to show every transaction the last search_transactions or find_related_transactions found, even in '
        'an earlier answer; the other filters are then not used.',
      ),
      _argTransactionIds: aiIntListParam('Show exactly these transaction ids; the other filters are then not used.'),
      _argSelectId: aiIntParam('Transaction id to select in the view.'),
    },
    required: <String>[_argLabel],
    run: (Map<String, dynamic> args) async {
      actions.add(_transactionsAction(args, data, found));
      return <String, String>{'status': _buttonAddedNote};
    },
  ),
  AiTool(
    name: 'open_view',
    description:
        'Adds a button under your answer that opens another view of the app, optionally filtered and on a row.',
    parameters: <String, Map<String, Object>>{
      _argLabel: aiStringParam('Short button text saying what will be shown.'),
      _argView: aiStringParam('The view to open.', values: _viewsByName.keys.toList()),
      _argSelectId: aiIntParam('Id of the row to select (account, category, payee... id).'),
      aiArgText: aiStringParam('Text the view keeps rows containing.'),
    },
    required: <String>[_argLabel, _argView],
    run: (Map<String, dynamic> args) async {
      final ViewId? viewId = _viewsByName[args.stringArg(_argView).toLowerCase()];
      if (viewId == null) {
        throw ArgumentError('Unknown view "${args[_argView]}"; use one of ${_viewsByName.keys.join(', ')}.');
      }
      actions.add(
        AiChatAction(
          label: args.stringArg(_argLabel),
          viewId: viewId,
          selectedId: args.intArg(_argSelectId) ?? -1,
          textFilter: args.stringArg(aiArgText),
        ),
      );
      return <String, String>{'status': _buttonAddedNote};
    },
  ),
];

/// Returns an action, shown as [label], that opens the Transactions view on exactly the transactions [ids],
/// selecting [selectedId].
AiChatAction aiShowTransactionsAction(List<int> ids, String label, {int selectedId = -1}) => AiChatAction(
  label: label,
  viewId: ViewId.viewTransactions,
  selectedId: selectedId,
  columnFilters: FieldFilters()
    ..add(FieldFilter(fieldName: SharedStrings.fieldId, strings: ids.map((int id) => '$id').toList())),
);

/// Returns the Transactions view action [args] describes: the transactions last [found], exactly those of its
/// ids, or its account and category names and dates as column filters, looked up in [data]. Throws when it would
/// show no transaction.
AiChatAction _transactionsAction(Map<String, dynamic> args, Data data, AiFoundTransactions? found) {
  final AiTransactionQuery query = AiTransactionQuery.fromArgs(args, data);
  final FieldFilters filters = FieldFilters();
  final bool lastFound = args.boolArg(_argLastFound) ?? false;
  final List<int> ids = lastFound ? (found?.ids ?? <int>[]) : args.intListArg(_argTransactionIds);
  if (lastFound && ids.isEmpty) {
    throw ArgumentError('No transaction was found yet; call search_transactions or find_related_transactions first.');
  }
  if (ids.isNotEmpty) {
    if (!ids.any((int id) => data.transactions.get(id) != null)) {
      throw ArgumentError('None of these transaction ids exists; use the ids the tools returned.');
    }
    return aiShowTransactionsAction(ids, args.stringArg(_argLabel), selectedId: args.intArg(_argSelectId) ?? -1);
  }
  if (query.run().isEmpty) {
    throw ArgumentError(
      'No transaction matches these filters, so the button would open an empty list. text must be words written '
      'in the transactions; to show specific rows, give transaction_ids.',
    );
  }
  final List<String> accountNames = query.accountIds
      .map((int id) => data.accounts.get(id))
      .whereType<Account>()
      .map((Account account) => account.fieldName.value)
      .toList();
  if (accountNames.isNotEmpty) {
    filters.add(FieldFilter(fieldName: columnIdAccount, strings: accountNames));
  }
  if (query.category.isNotEmpty) {
    filters.add(
      transactionsOfCategoriesFilter(
        aiCategoryIdsNamed(
          query.category,
          data,
        ).map((int id) => data.categories.get(id)).whereType<Category>().map((Category c) => c.name).toList(),
      ),
    );
  }
  if (query.dateFrom != null || query.dateTo != null) {
    filters.add(
      FieldFilter(
        fieldName: columnIdDate,
        byDateRange: true,
        strings: <String>[dateToString(query.dateFrom ?? _earliestDate), dateToString(query.dateTo ?? _latestDate)],
      ),
    );
  }
  return AiChatAction(
    label: args.stringArg(_argLabel),
    viewId: ViewId.viewTransactions,
    selectedId: args.intArg(_argSelectId) ?? -1,
    textFilter: args.stringArg(aiArgText),
    columnFilters: filters,
  );
}
