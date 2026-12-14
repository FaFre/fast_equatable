## Overview

This package provides value-based equality as a `mixin` with optional hash caching for immutable objects.

It can cache `hashCode` values to improve the speed of repeated `Map` and `Set` operations on immutable objects.

By default the widely spread [Jenkins hash function](https://en.wikipedia.org/wiki/Jenkins_hash_function) is used, but you can also provide your own hash engine as long as equal instances of the same runtime type use the same hashing behavior.

Objects of any kind are allowed into `hashParameters`. Values are compared with the same rules at every nesting depth and are hashed consistently with those rules:

- `FastEquatable` objects are compared with their own `operator ==` and hashed with their own `hashCode`, even when they also implement a collection. They never equal a collection or `TypedData` value that isn't a `FastEquatable`.
- `TypedData` (e.g. `Uint8List`, `Float64List`, `ByteData`) and `ByteBuffer` are compared by their bytes and are only equal to values of the same element type. A `Uint8List` never equals a plain `List<int>`, and `0.0` and `-0.0` in a `Float64List` differ. On native platforms they are hashed with the extremely fast xxh3 algorithm.
- A `Set` only equals another `Set`, and a `Map` only equals another `Map`, both compared by their contents.
- Any other `Iterable`, including `List`, equals another such `Iterable` with equal elements in the same order, regardless of which side is a `List`.
- Everything else is compared with `operator ==` and hashed with `hashCode`.

When you use your own classes make sure to use the `FastEquatable` mixin as well, or make sure at least `hashCode` and `operator ==` are overridden.

`==` is always based on the current values in `hashParameters` and never computes the hashes of the objects being compared. When both objects cache their hash and have already computed it, a mismatch rejects them early. Comparing `Set`s may hash their elements. For `Map`s, if the in-order entry comparison fails, the fallback may hash keys and values. `cacheHash` only affects whether `hashCode` is cached and should therefore only be enabled for immutable objects.

## Example

```dart
class FastEquatableCached with FastEquatable {
  final String value1;
  final List<String>? value2;

  FastEquatableCached(this.value1, this.value2);

  @override
  //This is a immutable object, so we want to cache the hash
  bool get cacheHash => true;

  @override
  List<Object?> get hashParameters => [value1, value2];
}
```

## Benchmark

The `example` contains a benchmark that inserts objects into a new `Set` ten times, comparing `fast_equatable` with [`equatable`](https://pub.dev/packages/equatable) 3.0.0. *Mutable* objects recompute their hash on every use (`cacheHash: false`), *immutable* ones cache it (the default).

| Objects | `equatable` | `fast_equatable` (mutable) | `fast_equatable` (immutable) |
|---|---|---|---|
| 1,000,000 with string fields | 5.28 s | 4.60 s (1.1× faster) | 1.50 s (3.5× faster) |
| 10,000 with 1,000-element `Uint32List` fields | 5.08 s | 0.84 s (6× faster) | 3.6 ms (~1,400× faster) |

Measured on native AOT (`dart compile exe example/bin/example.dart`). Figures vary by machine.
