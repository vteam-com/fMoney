import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';

// No data file controller is created in this file, which runs in its own isolate: the data uses
// DataAccess's own defaults, as code that runs before the app's controller exists does.
void main() {
  test('the data counts its unsaved changes and closes before any data file controller exists', () {
    Data().clearExistingData();
    // Adding notifies, which recalculates the data and reports the change
    Data().accounts.appendNewMoneyObject(Account());
    expect(DataAccess.trackMutations.added, 1);
    expect(DataAccess.trackMutations.isMutated(), isTrue);

    Data().close();
    expect(DataAccess.trackMutations.isMutated(), isFalse);
  });
}
