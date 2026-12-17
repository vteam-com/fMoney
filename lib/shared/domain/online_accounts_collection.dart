import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/online_account_entity.dart';

/// Represents online accounts.
class OnlineAccounts extends MoneyObjects<OnlineAccount> {
  /// Creates the collection of the OnlineAccounts table.
  OnlineAccounts()
    : super(tableName: SharedStrings.tableOnlineAccounts, displayNameKey: AppTranslationKeys.collectionOnlineAccounts);

  @override
  OnlineAccount instanceFromJson(MyJson json) {
    return OnlineAccount.fromJson(json);
  }
}
