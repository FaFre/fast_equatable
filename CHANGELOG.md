## 3.0.0
- **Breaking:** Compare `TypedData` and `ByteBuffer` values by element type and bytes at every nesting depth and on every platform, matching how they are hashed. A `Uint8List` no longer equals a plain `List<int>` (it did when uncached or nested in a collection), typed lists of different element types are never equal, and `Float64List` values holding `0.0` and `-0.0` are no longer equal. Two `ByteData` values with the same bytes are now equal, as are two `ByteBuffer` values with the same bytes.
- **Breaking:** Compare values inside `hashParameters` with their own `==`, as values nested in collections already were, instead of also requiring the same runtime type. Values such as `Uri.parse(...)` and `Uri.http(...)` that are `==` are now equal. `FastEquatable.==` itself still requires both objects to have the same runtime type.
- Fix values inside `hashParameters` bypassing a custom `==` on nested `FastEquatable` objects.
- Fix `FastEquatable` values that also implement a collection being compared as collections when nested in a collection. They are now compared with their own `==` at every depth, and never equal a collection that isn't a `FastEquatable`.
- Fix iterable equality depending on operand order. A `List` and a lazy `Iterable` with the same elements are now equal either way round, at every nesting depth, and a `Set` only equals another `Set`.
- Fix `TypedData` views of 4 bytes or more hashing the wrong bytes on native platforms, which made equal views hash differently.
- Fix `==` and `hashCode` throwing for classes with empty `hashParameters`.
- Fix compilation for JavaScript targets without `dart:html`, such as Node.js and `--no-deprecated-js-interop` builds. xxh3 is now only used where `dart:io` is available, and other platforms hash bytes with a portable algorithm.
- Reduce hash collisions for collections. Elements that hash to `0` (such as `0` or an empty collection), lists of different lengths, and maps with swapped values no longer produce identical hashes.
- Improve performance on native platforms (AOT):
  - `==` no longer computes the hashes of the objects being compared. When both objects cache their hash and have already computed it, a mismatch still rejects them early. Set comparisons may hash elements, and map comparisons may hash keys and values if the in-order entry comparison fails.
  - Faster hashing and comparison of strings, numbers and booleans.
  - Faster comparison of maps whose entries are in the same order.
  - Compare typed data 8 bytes at a time.
- Use `Uint32List` in the example benchmark so it also runs on the web, and compare against `equatable` 3.0.0.

## 2.0.0
- **Breaking:** Make `==` value-based by comparing `hashParameters` directly instead of relying on hash equality or equality policy flags.
- **Breaking:** Remove per-instance `hashEngine` configuration from `EquatableValue`.
- **Breaking:** Stop treating `EquatableValue.immutable` as part of semantic identity.
- Deprecate `additionalEqualityCheck`, which no longer affects equality.
- Fix nested `FastEquatable` comparisons so later fields are no longer skipped.
- Add a hash-mismatch fast reject before the final value comparison.
- Fix `TypedData` hashing to respect the view's `offsetInBytes` and `lengthInBytes`.
- Add regression tests for nested values, equality policy independence, `EquatableValue`, and `TypedData` views.

## 1.3.1
- Fix compatibility issue of `xxh3` for web

## 1.3.0
- Set `cacheHash` default to `true` e.g. assuming immutability
- Expose `EquatableValue` wrapper

## 1.2.0
- Use `xxh3` for `TypedData`
- Export `secureHash` through `hash.dart`
- Refactored codebase

## 1.1.0
- Added `mustBeOverriden` and `mustCallSuper` annotation
- **Potentially Breaking:** Simplify codebase by removing internal `IFastEquatable`

## 1.0.0
- Updated to Dart 3
- Switched from `lints` to `lint`
- Fixed lints
- Minor performance optimizations

## 0.9.1

- Added `meta` dependency
- Annotated some members with `@protected`

## 0.9.0

- Initial version.
