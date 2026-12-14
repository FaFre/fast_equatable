import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:fast_equatable/src/domain/fast_equatable.dart';
import 'package:fast_equatable/src/helpers/secure_hashing/portable.dart'
    if (dart.library.io) 'package:fast_equatable/src/helpers/secure_hashing/native.dart';

const _setEquality = SetEquality<Object?>(ValueEquality());
const _mapEquality = MapEquality<Object?, Object?>(
  keys: ValueEquality(),
  values: ValueEquality(),
);
const _listEquality = ListEquality<Object?>(ValueEquality());
const _iterableEquality = IterableEquality<Object?>(ValueEquality());

const _hashMask = 0x7fffffff;

// Distinct non-zero seeds per collection kind: values that hash to 0 (such as
// `0` or an empty collection) still change the hash, and empty collections of
// different kinds don't collide.
const _orderedSeed = 0x2545f491;
const _setSeed = 0x1b873593;
const _mapSeed = 0x6b43a9b5;

/// The equality applied to `hashParameters` values, at every nesting depth.
///
/// [equals] and [hash] follow the same rules, so equal values always have the
/// same hash. The collection and binary rules require both values to be of
/// the same kind, so their result never depends on the order of the
/// operands:
///
/// * [FastEquatable] values are compared with their own `==` and hashed with
///   their own `hashCode`. This takes precedence over the rules below, so a
///   [FastEquatable] that also implements a collection keeps its equality.
///   A [FastEquatable] is never equal to a collection or binary value that
///   isn't one, as those are hashed by their contents.
/// * [TypedData] and [ByteBuffer] values are equal when they have the same
///   element type and the same bytes. A `Uint8List` is never equal to a plain
///   `List<int>`, and a `Float64List` holding `0.0` is not equal to one
///   holding `-0.0`.
/// * A [Set] is only equal to another [Set] with equal elements.
/// * A [Map] is only equal to another [Map] with equal keys and values.
/// * Any other [Iterable], including a [List], is only equal to another such
///   [Iterable] with equal elements in the same order.
/// * Any other value is compared with `==` and hashed with `hashCode`.
class ValueEquality implements Equality<Object?> {
  const ValueEquality();

  @override
  bool equals(Object? a, Object? b) {
    if (identical(a, b)) return true;

    // Leaf fast path: these are never collections, so the result matches the
    // general rules below.
    if (a is String || a is num || a is bool) return a == b;

    if (a is FastEquatable || b is FastEquatable) {
      // A FastEquatable is hashed with its own hashCode, but a collection or
      // binary value that isn't one is hashed by its contents, so such a pair
      // is never equal.
      if (a is! FastEquatable && _isStructural(a) ||
          b is! FastEquatable && _isStructural(b)) {
        return false;
      }
      return a == b;
    }
    if (_isBinary(a) || _isBinary(b)) {
      return _binaryType(a) == _binaryType(b) &&
          bytesEqual(_bytesOf(a!), _bytesOf(b!));
    }
    if (a is Set || b is Set) {
      return a is Set && b is Set && _setEquality.equals(a, b);
    }
    if (a is Map || b is Map) {
      if (a is! Map || b is! Map) return false;
      if (a.length != b.length) return false;
      return _entriesEqualInOrder(a, b) || _mapEquality.equals(a, b);
    }
    if (a is Iterable || b is Iterable) {
      if (a is! Iterable || b is! Iterable) return false;
      return a is List && b is List
          ? _listEquality.equals(a, b)
          : _iterableEquality.equals(a, b);
    }

    return a == b;
  }

  @override
  int hash(Object? o) {
    if (o is String || o is num || o is bool || o == null) return o.hashCode;
    if (o is FastEquatable) return o.hashCode;
    if (_isBinary(o)) return hashBytes(_bytesOf(o));
    if (o is Set) return _hashSet(o);
    if (o is Map) return _hashMap(o);
    // Lists and other iterables hash with the same algorithm, as they can be
    // equal to each other.
    if (o is List) return _hashList(o);
    if (o is Iterable) return _hashIterable(o);

    return o.hashCode;
  }

  int _hashList(List list) {
    final length = list.length;
    var result = _orderedSeed;
    for (var i = 0; i < length; i++) {
      result = _combine(result, hash(list[i]));
    }
    return _finish(_combine(result, length));
  }

  int _hashIterable(Iterable iterable) {
    var result = _orderedSeed;
    var length = 0;
    for (final element in iterable) {
      result = _combine(result, hash(element));
      length++;
    }
    return _finish(_combine(result, length));
  }

  /// Order-independent: sums the element hashes.
  int _hashSet(Set set) {
    var sum = 0;
    for (final element in set) {
      sum = (sum + hash(element)) & _hashMask;
    }
    return _finish(_combine(_combine(_setSeed, sum), set.length));
  }

  /// Order-independent: sums the entry hashes. Each entry mixes its key and
  /// value, so swapping values between keys changes the hash.
  int _hashMap(Map map) {
    var sum = 0;
    map.forEach((key, value) {
      final entry = _combine(_combine(_mapSeed, hash(key)), hash(value));
      sum = (sum + _finish(entry)) & _hashMask;
    });
    return _finish(_combine(_combine(_mapSeed, sum), map.length));
  }

  @override
  bool isValidKey(Object? o) => true;

  /// Whether [a] and [b] hold equal entries in the same iteration order.
  ///
  /// `true` proves equality for any kind of map, without hashing. `false`
  /// proves nothing (the order may differ), so the caller falls back to the
  /// full comparison.
  bool _entriesEqualInOrder(Map a, Map b) {
    final keysA = a.keys.iterator;
    final valuesA = a.values.iterator;
    final keysB = b.keys.iterator;
    final valuesB = b.values.iterator;
    while (keysA.moveNext() && keysB.moveNext()) {
      valuesA.moveNext();
      valuesB.moveNext();
      if (!equals(keysA.current, keysB.current) ||
          !equals(valuesA.current, valuesB.current)) {
        return false;
      }
    }
    return true;
  }
}

/// One step of Jenkins's one-at-a-time hash.
@pragma('vm:prefer-inline')
int _combine(int hash, int value) {
  var result = (hash + value) & _hashMask;
  result = (result + (result << 10)) & _hashMask;
  return result ^ (result >> 6);
}

@pragma('vm:prefer-inline')
int _finish(int hash) {
  var result = (hash + (hash << 3)) & _hashMask;
  result ^= result >> 11;
  return (result + (result << 15)) & _hashMask;
}

@pragma('vm:prefer-inline')
bool _isBinary(Object? o) => o is TypedData || o is ByteBuffer;

/// Whether [o] is hashed by its contents rather than its `hashCode`, unless
/// it's a [FastEquatable].
@pragma('vm:prefer-inline')
bool _isStructural(Object? o) => o is Iterable || o is Map || _isBinary(o);

/// The element type of a [TypedData] or [ByteBuffer], or `null` for any
/// other value. Views and plain lists of one element type share the same
/// result.
Type? _binaryType(Object? o) {
  if (!_isBinary(o)) return null;

  return switch (o) {
    Uint8ClampedList() => Uint8ClampedList,
    Uint8List() => Uint8List,
    ByteData() => ByteData,
    ByteBuffer() => ByteBuffer,
    Int8List() => Int8List,
    Int16List() => Int16List,
    Uint16List() => Uint16List,
    Int32List() => Int32List,
    Uint32List() => Uint32List,
    Int64List() => Int64List,
    Uint64List() => Uint64List,
    Float32List() => Float32List,
    Float64List() => Float64List,
    Int32x4List() => Int32x4List,
    Float32x4List() => Float32x4List,
    Float64x2List() => Float64x2List,
    _ => o.runtimeType,
  };
}

/// The bytes of a [TypedData] or [ByteBuffer], respecting view bounds.
Uint8List _bytesOf(Object o) => switch (o) {
      final Uint8List bytes => bytes,
      final TypedData data => Uint8List.sublistView(data),
      final ByteBuffer buffer => buffer.asUint8List(),
      _ => throw ArgumentError.value(o, 'o', 'Not binary data'),
    };
