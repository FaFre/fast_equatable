import 'package:fast_equatable/src/domain/engines/abstract/i_hash_engine.dart';
import 'package:fast_equatable/src/domain/engines/jenkins_hash_engine.dart';
import 'package:fast_equatable/src/helpers/value_equality.dart';
import 'package:meta/meta.dart';

// ignore: missing_override_of_must_be_overridden
mixin FastEquatable {
  int? _cachedHash;

  /// Retained for backwards compatibility.
  ///
  /// Equality always compares [hashParameters] directly.
  @Deprecated(
    'Equality always compares hashParameters directly. '
    'This flag no longer affects ==.',
  )
  bool get additionalEqualityCheck => true;

  /// Whether to cache the hash after first initial calculation
  /// This itend to be used for immutable classes only.
  ///
  /// Caching makes sense when a lot of equality checks on different objects
  /// are happening
  bool get cacheHash => true;

  /// Allows using a custom hash engine.
  ///
  /// To preserve the `==`/`hashCode` contract, equal instances of the same
  /// runtime type must resolve to the same hash engine behavior.
  ///
  /// Equality may use cached hashes as a fast reject before comparing
  /// [hashParameters] directly.
  IHashEngine get hashEngine => const JenkinsHashEngine();

  /// The instances to generate the hash from and ultimately should uniqely
  /// identify an object
  @mustBeOverridden
  @mustCallSuper
  List<Object?> get hashParameters;

  @override
  int get hashCode {
    if (cacheHash) {
      return _cachedHash ??= hashEngine.calculateHash(hashParameters);
    }

    return hashEngine.calculateHash(hashParameters);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FastEquatable &&
            runtimeType == other.runtimeType &&
            _equalsSameType(other));
  }

  /// Compares with [other], which has the same runtime type and therefore
  /// also mixes in [FastEquatable] and has a hash cache.
  bool _equalsSameType(FastEquatable other) {
    // Cached hashes only reject unequal objects early: computing them here
    // would cost more than comparing.
    final hash = _cachedHash;
    final otherHash = other._cachedHash;
    if (hash != null &&
        otherHash != null &&
        hash != otherHash &&
        cacheHash &&
        other.cacheHash) {
      return false;
    }

    return fastEquals(this, other);
  }
}

const _valueEquality = ValueEquality();

/// Compares the [FastEquatable.hashParameters] of [main] and [other].
///
/// Works with any [FastEquatable] implementation, including classes that
/// implement it as an interface instead of mixing it in.
bool fastEquals(FastEquatable main, FastEquatable other) {
  if (identical(main, other)) return true;

  final params = main.hashParameters;
  final otherParams = other.hashParameters;

  final length = params.length;
  if (length != otherParams.length) return false;

  for (var i = 0; i < length; i++) {
    if (!_valueEquality.equals(params[i], otherParams[i])) return false;
  }

  return true;
}
