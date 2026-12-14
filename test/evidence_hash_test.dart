
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tracechain/evidence_service.dart';

void main() {
  group('Evidence SHA-256 integrity', () {
    test('generates the correct SHA-256 for abc', () {
      final bytes = Uint8List.fromList(utf8.encode('abc'));

      final hash = EvidenceService.calculateSha256(bytes);

      expect(
        hash,
        'ba7816bf8f01cfea414140de5dae2223'
        'b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('same file bytes generate the same hash', () {
      final first = Uint8List.fromList([1, 2, 3, 4]);
      final second = Uint8List.fromList([1, 2, 3, 4]);

      expect(
        EvidenceService.calculateSha256(first),
        EvidenceService.calculateSha256(second),
      );
    });

    test('modified file bytes generate a different hash', () {
      final original = Uint8List.fromList([1, 2, 3, 4]);
      final modified = Uint8List.fromList([1, 2, 3, 5]);

      expect(
        EvidenceService.calculateSha256(original),
        isNot(EvidenceService.calculateSha256(modified)),
      );
    });

    test('generates a valid 64-character hash', () {
      final bytes = Uint8List.fromList([10, 20, 30]);

      final hash = EvidenceService.calculateSha256(bytes);

      expect(hash.length, 64);
      expect(RegExp(r'^[a-f0-9]{64}$').hasMatch(hash), isTrue);
    });
  });
}
