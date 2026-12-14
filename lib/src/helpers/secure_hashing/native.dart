import 'dart:typed_data';

import 'package:xxh3/xxh3.dart';

/// Hashes [bytes] with xxh3.
int hashBytes(Uint8List bytes) {
  // xxh3 reads its input through a view of the whole underlying buffer, so a
  // view that doesn't span its buffer would hash the wrong bytes. Copy those.
  final spansBuffer = bytes.offsetInBytes == 0 &&
      bytes.lengthInBytes == bytes.buffer.lengthInBytes;

  return xxh3(spansBuffer ? bytes : Uint8List.fromList(bytes));
}

/// Whether [a] and [b] hold the same bytes, compared 8 bytes at a time when
/// both are 8-byte aligned.
bool bytesEqual(Uint8List a, Uint8List b) {
  final length = a.length;
  if (length != b.length) return false;

  var i = 0;
  if (length >= 64 && a.offsetInBytes & 7 == 0 && b.offsetInBytes & 7 == 0) {
    final words = length >> 3;
    final wordsA = a.buffer.asInt64List(a.offsetInBytes, words);
    final wordsB = b.buffer.asInt64List(b.offsetInBytes, words);
    for (; i < words; i++) {
      if (wordsA[i] != wordsB[i]) return false;
    }
    i = words << 3;
  }
  for (; i < length; i++) {
    if (a[i] != b[i]) return false;
  }

  return true;
}
