import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'package:collection/collection.dart';

import 'package:fast_equatable/fast_equatable.dart';
import 'package:fast_equatable/hash.dart';
import 'package:test/test.dart';

class TestClass with FastEquatable {
  final String value1;
  final List<Object>? value2;

  TestClass(
    this.value1,
    this.value2,
    this.cacheHash,
    this.additionalEqualityCheck,
  );

  @override
  // ignore: overridden_fields
  bool additionalEqualityCheck;

  @override
  bool cacheHash;

  @override
  List<Object?> get hashParameters => [value1, value2];
}

class TestRef with FastEquatable {
  final TestClass testClass;

  TestRef(this.testClass);

  @override
  bool get cacheHash => false;

  @override
  List<Object?> get hashParameters => [testClass];
}

class NestedPair with FastEquatable {
  final TestClass nested;
  final String tail;

  NestedPair(this.nested, this.tail);

  @override
  bool get cacheHash => false;

  @override
  List<Object?> get hashParameters => [nested, tail];
}

class TestExtClass extends TestClass {
  final List<TestClass?> additionalParam;

  TestExtClass(
    super.value1,
    super.value2,
    super.cachedHash,
    super.additionalEqualityCheck,
    this.additionalParam,
  );

  @override
  bool get cacheHash => false;

  @override
  List<Object?> get hashParameters =>
      [...super.hashParameters, additionalParam];
}

class Status with FastEquatable {
  final int code;
  final String detail;

  Status(this.code, this.detail);

  @override
  List<Object?> get hashParameters => [code, detail];

  // Statuses are equal by code alone.
  @override
  bool operator ==(Object other) => other is Status && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

/// A collection whose equality also depends on a non-element field.
class Page extends ListBase<String> with FastEquatable {
  final int number;
  final List<String> _items;

  Page(this.number, List<String> items) : _items = List.unmodifiable(items);

  @override
  int get length => _items.length;

  @override
  set length(int _) => throw UnsupportedError('Page is immutable');

  @override
  String operator [](int index) => _items[index];

  @override
  void operator []=(int index, String value) =>
      throw UnsupportedError('Page is immutable');

  @override
  List<Object?> get hashParameters => [number, _items];
}

class CountingHashEngine implements IHashEngine {
  static int calls = 0;

  const CountingHashEngine();

  @override
  int calculateHash(List<Object?> hashParameters) {
    calls++;
    return const JenkinsHashEngine().calculateHash(hashParameters);
  }
}

class Counted with FastEquatable {
  static int parameterReads = 0;

  final String value;

  Counted(this.value);

  @override
  IHashEngine get hashEngine => const CountingHashEngine();

  @override
  List<Object?> get hashParameters {
    parameterReads++;
    return [value];
  }
}

abstract interface class Coordinate {
  int get x;
}

/// Equal to any [Coordinate] with the same [x], in both directions.
class FastCoordinate with FastEquatable implements Coordinate {
  @override
  final int x;

  FastCoordinate(this.x);

  @override
  List<Object?> get hashParameters => [x];

  @override
  bool operator ==(Object other) => other is Coordinate && other.x == x;

  @override
  int get hashCode => x.hashCode;
}

/// Equal to any [Coordinate] with the same [x], in both directions.
class PlainCoordinate implements Coordinate {
  @override
  final int x;

  PlainCoordinate(this.x);

  @override
  bool operator ==(Object other) => other is Coordinate && other.x == x;

  @override
  int get hashCode => x.hashCode;
}

/// Counts its own hash computations, separately from its contents.
class Holder with FastEquatable {
  static int hashes = 0;

  final Object? value;

  Holder(this.value);

  @override
  List<Object?> get hashParameters => [value];

  // Only counts; equality stays the mixin's.
  @override
  // ignore: hash_and_equals
  int get hashCode {
    hashes++;
    return super.hashCode;
  }
}

abstract interface class Bag implements Iterable<String> {
  List<String> get items;
}

bool _sameItems(Bag bag, Object other) =>
    other is Bag && const ListEquality<String>().equals(bag.items, other.items);

/// An iterable with value equality that agrees with [PlainBag].
class FastBag extends IterableBase<String> with FastEquatable implements Bag {
  @override
  final List<String> items;

  FastBag(this.items);

  @override
  Iterator<String> get iterator => items.iterator;

  @override
  List<Object?> get hashParameters => [items];

  @override
  bool operator ==(Object other) => _sameItems(this, other);

  @override
  int get hashCode => Object.hashAll(items);
}

/// An iterable with value equality that agrees with [FastBag].
class PlainBag extends IterableBase<String> implements Bag {
  @override
  final List<String> items;

  PlainBag(this.items);

  @override
  Iterator<String> get iterator => items.iterator;

  @override
  bool operator ==(Object other) => _sameItems(this, other);

  @override
  int get hashCode => Object.hashAll(items);
}

/// Implements [FastEquatable] as an interface instead of mixing it in.
// ignore: avoid_implementing_value_types
class ForwardingEquatable implements FastEquatable {
  final String value;

  ForwardingEquatable(this.value);

  @override
  List<Object?> get hashParameters => [value];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Marker with FastEquatable {
  @override
  List<Object?> get hashParameters => [];
}

void main() {
  final rand = Random();

  group('FastEquatable Mixin', () {
    test('Simple equals', () {
      final a = TestClass('value1', null, false, false);
      final b = TestClass('value1', null, false, false);

      expect(a == b, isTrue);
      expect(a.hashCode, equals(b.hashCode));
    });

    test('Simple unequals', () {
      final a = TestClass('value1', null, false, false);
      final b = TestClass('value2', null, false, false);

      expect(a == b, isFalse);
    });

    test('Simple value equals', () {
      final a = EquatableValue(['value1', null, false, false]);
      final b = EquatableValue(['value1', null, false, false]);

      expect(a == b, isTrue);
      expect(a.hashCode, equals(b.hashCode));
    });

    test('Simple value unequals', () {
      final a = EquatableValue(['value1', null, false, false]);
      final b = EquatableValue(['value2', null, false, false]);

      expect(a == b, isFalse);
    });

    test('Simple with raw equals', () {
      final values = List.generate(10, (_) => rand.nextInt(0xFF));

      final a = TestClass('value1', Uint32List.fromList(values), false, false);
      final b = TestClass('value1', Uint32List.fromList(values), false, false);

      expect(a == b, isTrue);
      expect(a.hashCode, equals(b.hashCode));
    });

    test('Simple raw unequals', () {
      final data =
          Uint8List.fromList(List.generate(10, (_) => rand.nextInt(0xFF)));
      final data2 =
          Uint8List.fromList(List.generate(10, (_) => rand.nextInt(0xFF)));

      final a = TestClass('value1', data, false, false);
      final b = TestClass('value1', data2, false, false);

      expect(a == b, isFalse);
    });

    test('Simple equals iterable', () {
      final a = TestClass('value1', ['1', '2'], false, false);
      final b = TestClass('value1', ['1', '2'], false, false);

      expect(a == b, isTrue);
      expect(a.hashCode, equals(b.hashCode));
    });

    test('Simple unequals iterable', () {
      final a = TestClass('value1', ['1', '2'], false, false);
      final b = TestClass('value1', ['2', '1'], false, false);

      expect(a == b, isFalse);
      expect(a.hashCode, isNot(b.hashCode));
    });

    test('Equals null', () {
      final a = TestClass('value1', null, false, false);
      final b = TestClass('value1', [], false, false);

      expect(a == b, isFalse);
    });

    test('Cache hashcode with additional equals', () {
      final a = TestClass('value1', [], true, true);
      final b = TestClass('value1', [], true, true);

      expect(a == b, isTrue);
      b.value2!.add('this is bad');
      expect(a != b, isTrue);
    });

    test('Equality ignores cache and additional equality policy', () {
      final a = TestClass('value1', [], true, false);
      final b = TestClass('value1', [], false, true);

      expect(a == b, isTrue);
      b.value2!.add('this is bad');
      expect(a == b, isFalse);
    });

    test('Uncached hashcode', () {
      final a = TestClass('value1', [], false, false);
      final b = TestClass('value1', [], false, false);

      expect(a == b, isTrue);
      b.value2!.add('add new');
      expect(a == b, isFalse);
      expect(a.hashCode, isNot(b.hashCode));
    });

    test('Testing identical reference', () {
      final a = TestClass('value1', [], false, false);

      final refA = TestRef(a);
      final refB = TestRef(a);

      expect(refA == refB, isTrue);
      a.value2!.add('add new');
      expect(refA == refB, isTrue);
      expect(refA.hashCode, equals(refB.hashCode));
    });
  });

  test('Testing extended classes unequal', () {
    final a = TestClass('d', [], false, false);
    final b = TestClass(String.fromCharCode(0x64), [], false, false);

    final c = TestExtClass(
      String.fromCharCode(0x64),
      [],
      false,
      false,
      [b],
    );

    final d = TestExtClass(
      String.fromCharCode(0x64),
      [],
      false,
      false,
      [],
    );

    expect(a == b, isTrue);
    expect(a.hashCode, equals(b.hashCode));

    expect(c != d, isTrue);
    expect(c.hashCode != d.hashCode, isTrue);

    d.additionalParam.add(a);
    expect(c == d, isTrue);
    expect(c.hashCode, equals(d.hashCode));
  });

  test('Nested FastEquatable values do not skip trailing fields', () {
    final nestedA = TestClass('value1', ['nested'], false, false);
    final nestedB = TestClass('value1', ['nested'], true, true);

    final a = NestedPair(nestedA, 'tail-a');
    final b = NestedPair(nestedB, 'tail-b');

    expect(a == b, isFalse);
  });

  test('EquatableValue ignores immutable flag for equality', () {
    final a = EquatableValue(['value1', null], immutable: true);
    final b = EquatableValue(['value1', null], immutable: false);

    expect(a == b, isTrue);
    expect(a.hashCode, equals(b.hashCode));
  });

  test('secureHash respects TypedData view bounds', () {
    final viewA = ByteData.sublistView(Uint8List.fromList([1, 2, 3, 4]), 1, 3);
    final viewB = ByteData.sublistView(Uint8List.fromList([9, 2, 3, 8]), 1, 3);
    final viewC = ByteData.sublistView(Uint8List.fromList([1, 2, 4, 4]), 1, 3);

    expect(secureHash(viewA), equals(secureHash(viewB)));
    expect(secureHash(viewA), isNot(equals(secureHash(viewC))));

    expect(EquatableValue(viewA), equals(EquatableValue(viewB)));
    expect(EquatableValue(viewA), isNot(equals(EquatableValue(viewC))));
  });

  test('TypedData views hash like copies at every input size', () {
    // Covers each xxh3 input-size branch, with the view both at an offset
    // and at the start of a buffer that has trailing bytes.
    for (final length in [0, 1, 3, 4, 8, 9, 16, 17, 128, 129, 240, 241, 1000]) {
      final content = List.generate(length, (i) => (i * 7 + 1) & 0xFF);
      final copy = Uint8List.fromList(content);
      final buffer = Uint8List(length + 8)..fillRange(0, length + 8, 0xAB);

      for (final offset in [0, 3]) {
        buffer.setRange(offset, offset + length, content);
        final view = Uint8List.sublistView(buffer, offset, offset + length);
        final reason = 'length: $length, offset: $offset';

        expect(secureHash(view), equals(secureHash(copy)), reason: reason);
        expect(EquatableValue(view), equals(EquatableValue(copy)),
            reason: reason);
        buffer.fillRange(0, length + 8, 0xAB);
      }
    }
  });

  group('Equality contract', () {
    Map<String, Object?> json() => {
          'id': 1,
          'tags': ['a', 'b'],
          'meta': {
            'nested': [
              {'x': null},
              [1.5, true],
            ],
          },
        };

    final pairs = <(String, Object?, Object?, bool)>[
      ('typed list vs list', Uint8List.fromList([1, 2]), [1, 2], false),
      (
        'typed lists',
        Uint8List.fromList([1, 2]),
        Uint8List.fromList([1, 2]),
        true
      ),
      (
        'typed list view vs typed list',
        Uint8List.sublistView(Uint8List.fromList([0, 1, 2, 3]), 1, 3),
        Uint8List.fromList([1, 2]),
        true,
      ),
      (
        'different element types',
        Uint8List.fromList([1, 2]),
        Int8List.fromList([1, 2]),
        false,
      ),
      (
        'signed zeros',
        Float64List.fromList([0.0]),
        Float64List.fromList([-0.0]),
        false,
      ),
      (
        'byte buffers',
        Uint8List.fromList([1, 2]).buffer,
        Uint8List.fromList([1, 2]).buffer,
        true,
      ),
      (
        'ByteData vs typed list',
        ByteData.sublistView(Uint8List.fromList([1, 2])),
        Uint8List.fromList([1, 2]),
        false,
      ),
      (
        'nested typed list vs list',
        [
          Uint8List.fromList([1])
        ],
        [
          [1],
        ],
        false,
      ),
      ('lazy iterable vs list', [1, 2].map((e) => e), [1, 2], true),
      (
        'nested lazy iterable vs list',
        [
          [1, 2].map((e) => e),
        ],
        [
          [1, 2],
        ],
        true,
      ),
      (
        'map with lazy iterable value',
        {
          'k': [1].map((e) => e),
        },
        {
          'k': [1],
        },
        true,
      ),
      ('set vs list', {1, 2}, [1, 2], false),
      (
        'large typed lists differing in the last byte',
        Uint8List.fromList(List.generate(100, (i) => i * 3 & 0xFF)),
        Uint8List.fromList(List.generate(100, (i) => i * 3 & 0xFF))..[99] ^= 1,
        false,
      ),
      (
        'large typed lists, one an unaligned view',
        Uint8List.sublistView(
          Uint8List.fromList(
              [7, 7, 7, ...List.generate(100, (i) => i * 3 & 0xFF)]),
          3,
        ),
        Uint8List.fromList(List.generate(100, (i) => i * 3 & 0xFF)),
        true,
      ),
      ('maps in different order', {'a': 1, 'b': 2}, {'b': 2, 'a': 1}, true),
      ('maps differing in a value', {'a': 1, 'b': 2}, {'a': 1, 'b': 3}, false),
      (
        'FastEquatable collections with different fields',
        Page(1, ['a']),
        Page(2, ['a']),
        false,
      ),
      ('equal FastEquatable collections', Page(1, ['a']), Page(1, ['a']), true),
      ('FastEquatable collection vs list', Page(1, ['a']), ['a'], false),
      (
        'FastEquatable iterable vs plain iterable with agreeing ==',
        FastBag(['a']),
        PlainBag(['a']),
        false,
      ),
      (
        'FastEquatable vs plain value with agreeing ==',
        FastCoordinate(1),
        PlainCoordinate(1),
        true,
      ),
      ('set vs lazy iterable', {1, 2}, [1, 2].where((_) => true), false),
      ('map vs list', {0: 'a'}, ['a'], false),
      ('int vs double', 1, 1.0, true),
      (
        'equal values of different runtime types',
        Uri.parse('http://a.com/'),
        Uri.http('a.com', '/'),
        true,
      ),
      ('null vs list', null, <Object>[], false),
      (
        'List implementations',
        UnmodifiableListView([1, 2]),
        [1, 2],
        true,
      ),
      ('Set implementations', SplayTreeSet.of([2, 1]), {1, 2}, true),
      (
        'Map implementations in different orders',
        SplayTreeMap.of({'b': 2, 'a': 1}),
        {'b': 2, 'a': 1},
        true,
      ),
      (
        'maps keyed by value objects in different orders',
        {EquatableValue('a'): 1, EquatableValue('b'): 2},
        {EquatableValue('b'): 2, EquatableValue('a'): 1},
        true,
      ),
      (
        'maps with different keys and null values',
        {'x': null},
        {'y': null},
        false
      ),
      (
        'maps with a null value under different keys',
        {'a': 1, 'b': null},
        {'a': 1, 'c': null},
        false,
      ),
      ('maps with values of different types', {'b': '2'}, {'b': 2}, false),
      ('equal JSON-like structures', json(), json(), true),
      (
        'JSON-like structures differing deep inside',
        json(),
        json()
          ..['meta'] = {
            'nested': [
              {'x': 0},
              [1.5, true],
            ],
          },
        false,
      ),
    ];

    for (final (name, a, b, equal) in pairs) {
      test('$name: symmetric, cache independent, consistent with hashCode', () {
        for (final cache in [true, false]) {
          final x = EquatableValue<Object?>(a, immutable: cache);
          final y = EquatableValue<Object?>(b, immutable: cache);
          final reason = 'cacheHash: $cache';

          expect(x == y, equal, reason: reason);
          expect(y == x, equal, reason: reason);

          final xHash = x.hashCode;
          final yHash = y.hashCode;
          if (equal) expect(xHash, equals(yHash), reason: reason);

          // Cached hashes must not change the result.
          expect(x == y, equal, reason: '$reason, after hashing');
          expect(y == x, equal, reason: '$reason, after hashing');
          if (equal) {
            expect(<Object>{x}.contains(y), isTrue, reason: reason);
          }
        }
      });
    }

    test('Nested FastEquatable values use their == override', () {
      final a = Status(1, 'first');
      final b = Status(1, 'second');

      expect(EquatableValue(a), equals(EquatableValue(b)));
      expect(EquatableValue(a).hashCode, equals(EquatableValue(b).hashCode));
      expect(EquatableValue([a]), equals(EquatableValue([b])));
    });

    test('FastEquatable collections keep their own equality in a Set', () {
      final pages = {
        EquatableValue(Page(1, ['a', 'b'])),
        EquatableValue(Page(2, ['a', 'b'])),
      };

      expect(pages, hasLength(2));
      expect(pages.contains(EquatableValue(Page(2, ['a', 'b']))), isTrue);
    });

    test('== does not compute the hashes of the compared objects', () {
      CountingHashEngine.calls = 0;

      expect(Counted('a') == Counted('a'), isTrue);
      expect(Counted('a') == Counted('b'), isFalse);
      expect(CountingHashEngine.calls, 0);

      // Unordered comparisons may hash the elements, but not the objects
      // holding them.
      Holder.hashes = 0;
      expect(Holder({Counted('a'), Counted('b')}),
          equals(Holder({Counted('b'), Counted('a')})));
      expect(
        Holder({'k1': Counted('x'), 'k2': Counted('y')}),
        equals(Holder({'k2': Counted('y'), 'k1': Counted('x')})),
      );
      expect(Holder.hashes, 0);

      // Cached hashes still reject unequal values, without reading fields.
      final a = Counted('a')..hashCode;
      final b = Counted('b')..hashCode;
      Counted.parameterReads = 0;
      expect(a == b, isFalse);
      expect(Counted.parameterReads, 0);
    });

    test('fastEquals works with interface implementations', () {
      expect(
        fastEquals(ForwardingEquatable('a'), ForwardingEquatable('a')),
        isTrue,
      );
      expect(
        fastEquals(ForwardingEquatable('a'), ForwardingEquatable('b')),
        isFalse,
      );
    });

    test('Stale cached hashes are ignored once caching is disabled', () {
      final a = TestClass('value', ['a'], true, false);
      final b = TestClass('value', ['b'], true, false);
      expect(a.hashCode, isNot(b.hashCode));

      a.cacheHash = false;
      b.cacheHash = false;
      b.value2!
        ..clear()
        ..add('a');

      expect(a.hashCode, equals(b.hashCode));
      expect(a == b, isTrue);
    });

    test('Distinct collections avoid systematic hash collisions', () {
      final values = <Object?>[
        <int>[],
        [0],
        [0, 0],
        [0, 0, 0],
        [5],
        [0, 5],
        [5, 0],
        [<int>[]],
        [<int>[], <int>[]],
        <int>{},
        {0},
        {0, 5},
        <int, int>{},
        {0: 0},
        {0: 0, 1: 0},
        {'a': 1, 'b': 2},
        {'a': 2, 'b': 1},
      ];
      final hashes = values.map(secureHash).toList();

      for (var i = 0; i < values.length; i++) {
        for (var j = i + 1; j < values.length; j++) {
          expect(
            hashes[i],
            isNot(hashes[j]),
            reason: '${values[i]} vs ${values[j]}',
          );
        }
      }
    });

    test('Only uncached hashes follow mutated collections', () {
      final values = ['a'];
      final cached = EquatableValue(values);
      final uncached = EquatableValue(values, immutable: false);
      final cachedHash = cached.hashCode;
      final uncachedHash = uncached.hashCode;

      values.add('b');

      expect(cached.hashCode, cachedHash);
      expect(uncached.hashCode, isNot(uncachedHash));
    });

    test('Values without fields are equal and usable as keys', () {
      final a = Marker();
      final b = Marker();

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect({a: 'value'}[b], equals('value'));
    });
  });
}
