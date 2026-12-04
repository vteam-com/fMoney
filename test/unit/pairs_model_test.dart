import 'package:flutter_test/flutter_test.dart';
import 'package:money/models/pairs_model.dart';

void main() {
  group('Pair', () {
    test('equal pairs compare equal and share a hash code', () {
      final Pair<String, int> pair = Pair<String, int>('a', 1);
      final Pair<String, int> same = Pair<String, int>('a', 1);

      expect(pair == pair, isTrue);
      expect(pair, equals(same));
      expect(pair.hashCode, same.hashCode);
    });

    test('pairs differ by either value, or when the other is not a pair of these types', () {
      final Pair<String, int> pair = Pair<String, int>('a', 1);

      expect(pair, isNot(equals(Pair<String, int>('b', 1))));
      expect(pair, isNot(equals(Pair<String, int>('a', 2))));
      expect(pair == Pair<Object, Object>('a', 1), isFalse);
      expect(pair == Object(), isFalse);
    });

    test('values can change and show in toString', () {
      final Pair<String, int> pair = Pair<String, int>('a', 1);
      pair.first = 'z';
      pair.second = 9;

      expect(pair.toString(), '(z, 9)');
    });
  });

  group('Triple', () {
    test('equal triples compare equal and share a hash code', () {
      final Triple<String, int, bool> triple = Triple<String, int, bool>('a', 1, true);
      final Triple<String, int, bool> same = Triple<String, int, bool>('a', 1, true);

      expect(triple == triple, isTrue);
      expect(triple, equals(same));
      expect(triple.hashCode, same.hashCode);
    });

    test('triples differ by any value', () {
      final Triple<String, int, bool> triple = Triple<String, int, bool>('a', 1, true);

      expect(triple, isNot(equals(Triple<String, int, bool>('b', 1, true))));
      expect(triple, isNot(equals(Triple<String, int, bool>('a', 2, true))));
      expect(triple, isNot(equals(Triple<String, int, bool>('a', 1, false))));
      expect(triple == Object(), isFalse);
    });

    test('values can change and show in toString', () {
      final Triple<String, int, bool> triple = Triple<String, int, bool>('a', 1, true);
      triple.first = 'z';
      triple.second = 9;
      triple.third = false;

      expect(triple.toString(), '(z, 9, false)');
    });
  });
}
