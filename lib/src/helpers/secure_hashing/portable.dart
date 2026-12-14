import 'dart:typed_data';

const _hashMask = 0x7fffffff;

/// Hashes [bytes] with Jenkins's one-at-a-time hash.
///
/// Used on platforms without `dart:io`, such as JavaScript and Wasm. xxh3
/// relies on 64-bit integer literals, which JavaScript can't represent.
int hashBytes(Uint8List bytes) {
  var hash = 0;
  for (var i = 0; i < bytes.length; i++) {
    hash = (hash + bytes[i]) & _hashMask;
    hash = (hash + (hash << 10)) & _hashMask;
    hash ^= hash >> 6;
  }
  hash = (hash + (hash << 3)) & _hashMask;
  hash ^= hash >> 11;
  return (hash + (hash << 15)) & _hashMask;
}

/// Whether [a] and [b] hold the same bytes.
bool bytesEqual(Uint8List a, Uint8List b) {
  final length = a.length;
  if (length != b.length) return false;

  for (var i = 0; i < length; i++) {
    if (a[i] != b[i]) return false;
  }

  return true;
}
