import 'dart:convert';

/// Legacy-compatible signed 64-bit FNV-1a cache name.
/// BigInt keeps the arithmetic exact on both native and JavaScript targets.
String stableMediaHash(String value) {
  var hash = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  for (final byte in utf8.encode(value)) {
    hash = ((hash ^ BigInt.from(byte)) * prime).toUnsigned(64);
  }
  return hash.toSigned(64).toRadixString(16).padLeft(16, '0');
}
