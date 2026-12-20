import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(resetTestData);

  test('an empty data object has no fields and keeps the id it is given', () {
    final EmptyDataObject empty = EmptyDataObject();

    expect(empty.uniqueId, -1);
    expect(empty.fieldDefinitions, isEmpty);
    expect(empty.getPersistableJSon(), isEmpty);

    empty.uniqueId = 7;
    expect(empty.uniqueId, 7);
  });

  test('rollup returns a single item and needs an entity override for several', () {
    final Account first = createTestAccount('A');
    final Account second = createTestAccount('B');

    expect(first.rollup(<DataObject>[first]), same(first));
    expect(() => first.rollup(<DataObject>[first, second]), throwsA(isA<AssertionError>()));
  });

  group('pending edits', () {
    late Account account;

    setUp(() {
      account = createTestAccount('Checking');
      // as if just saved: nothing is pending
      MoneyDataIO().capturePendingChanges(Data()).markSaved();
      DataAccess.trackMutations.setCounts(Data().countMutations());
    });

    test('an edit that puts every value back takes back its changed mark, and is still reported', () {
      int notifications = 0;
      DataAccess.trackMutations.addListener(() => notifications++);
      account.recordEdit(() => account.fieldName.value = 'Renamed');
      expect(account.mutation, MutationType.changed);
      expect(DataAccess.trackMutations.changed, 1);

      account.mutateField(account.fieldName.name, 'Checking', false);

      expect(account.mutation, MutationType.none);
      expect(account.valueBeforeEdit, isNull);
      expect(DataAccess.trackMutations.changed, 0);
      expect(notifications, 2);
    });

    test('setting a field to the value it has records no edit', () {
      account.mutateField(account.fieldName.name, 'Checking', false);

      expect(account.mutation, MutationType.none);
      expect(account.valueBeforeEdit, isNull);
      expect(DataAccess.trackMutations.isMutated(), isFalse);
    });

    test('deleting a changed object counts it as deleted only, as the tables do, and only once', () {
      account.recordEdit(() => account.fieldName.value = 'Renamed');

      Data().deleteItems(<DataObject>[account]);
      Data().deleteItems(<DataObject>[account]);

      expect(
        (
          added: DataAccess.trackMutations.added,
          changed: DataAccess.trackMutations.changed,
          deleted: DataAccess.trackMutations.deleted,
        ),
        (added: 0, changed: 0, deleted: 1),
      );
      expect(Data().countMutations(), (added: 0, changed: 0, deleted: 1));
    });
  });
}
