// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_destination_rules_helper.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Argument: the account the transfers are missing from.
const String _argAccountId = 'account_id';

/// Argument: the amount of the missing transfers.
const String _argAmount = 'amount';

/// Most transactions listed, so the result stays under the tool result size cap.
const int _maxListed = 60;

/// Returns the tool that finds the payments of [data] that should be transfers with an account but are not linked to
/// it, and remembers them in [found].
AiTool aiMissedTransfersTool(Data data, [AiFoundTransactions? found]) => AiTool(
  name: 'find_missed_transfers',
  description:
      'Finds payments that should be transfers to or from an account but are not linked to it: missing deposits, '
      'contributions or payments. They sit in other accounts as ordinary transactions, often with a category, and have '
      'the same amount and the same payee or memo as earlier transfers with that account. Returns their ids for '
      'make_transfer.',
  parameters: <String, Map<String, Object>>{
    _argAccountId: aiIntParam('Id of the account the transfers are missing from (from list_accounts).'),
    _argAmount: aiNumberParam('Only this amount, compared without its sign; omit for every amount.'),
  },
  required: <String>[_argAccountId],
  run: (Map<String, dynamic> args) async => _findMissedTransfers(args, data, found),
);

/// Returns the missed transfers of [data] with the account [args] names, and remembers them all in [found].
Map<String, Object> _findMissedTransfers(Map<String, dynamic> args, Data data, AiFoundTransactions? found) {
  final Account account = aiItemById(args.intArg(_argAccountId), data.accounts, 'list_accounts');
  final List<Transaction> missed = findMissedTransfersWith(
    account,
    data.getTransactions().where((Transaction t) => t.fieldStatus.value != TransactionStatus.voided).toList(),
    amount: args.doubleArg(_argAmount),
  );
  found?.remember(missed.map((Transaction t) => t.uniqueId));
  return <String, Object>{
    'account': account.fieldName.value,
    'account_id': account.uniqueId,
    ...aiLimitedRows(missed.map(aiTransactionRow).toList(), _maxListed),
    'next_step': missed.isEmpty
        ? 'No unlinked payment repeats the amount and the payee or memo of earlier transfers with this account. Look '
              'for others with search_transactions, is_transfer false, with the amount as min_amount and max_amount.'
        : 'Tell the user how many there are, their dates, amount, payee and account, and offer to turn them into '
              'transfers; when the user agrees, call make_transfer with these ids and this account_id.',
  };
}
