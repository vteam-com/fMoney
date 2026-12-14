import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/shared/domain/account_entity.dart';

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
}
