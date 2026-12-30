import 'dart:math';

/// Makes a random id (UUID version 4) in the format Postgres expects, e.g.
/// "3f2a9c1e-8b4d-4e2a-9f1c-2d7e5a6b8c90".
String newUuid() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // marks it as version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // marks the standard layout
  final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')];
  String part(int from, int to) => hex.sublist(from, to).join();
  return '${part(0, 4)}-${part(4, 6)}-${part(6, 8)}-${part(8, 10)}-'
      '${part(10, 16)}';
}
