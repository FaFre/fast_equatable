import 'package:fast_equatable/src/helpers/value_equality.dart';

const _valueEquality = ValueEquality();

/// Hashes [obj] consistently with how `FastEquatable` compares values.
///
/// Collections are hashed by their contents, and `TypedData` and
/// `ByteBuffer` by their bytes.
@pragma("vm:prefer-inline")
int secureHash(Object? obj) => _valueEquality.hash(obj);
