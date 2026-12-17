import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/transaction_extra_entity.dart';

/// Represents transaction extras.
class TransactionExtras extends MoneyObjects<TransactionExtra> {
  /// Creates the collection of the TransactionExtras table.
  TransactionExtras()
    : super(
        tableName: SharedStrings.tableTransactionExtras,
        displayNameKey: AppTranslationKeys.collectionTransactionExtras,
      );

  @override
  TransactionExtra instanceFromJson(MyJson json) {
    return TransactionExtra.fromJson(json);
  }
}
