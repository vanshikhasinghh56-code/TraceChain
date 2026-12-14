
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tracechain/evidence_service.dart';

void main() {
  group('Evidence upload validation', () {
    test('accepts a valid PDF file', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: 'case-1',
          fileName: 'evidence.pdf',
          fileBytes: Uint8List.fromList([1, 2, 3]),
        ),
        returnsNormally,
      );
    });

    test('rejects an empty case ID', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: '  ',
          fileName: 'evidence.pdf',
          fileBytes: Uint8List.fromList([1]),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an empty filename', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: 'case-1',
          fileName: ' ',
          fileBytes: Uint8List.fromList([1]),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an empty file', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: 'case-1',
          fileName: 'evidence.pdf',
          fileBytes: Uint8List(0),
        ),
        throwsArgumentError,
      );
    });

    test('rejects files larger than 20 MB', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: 'case-1',
          fileName: 'large.pdf',
          fileBytes: Uint8List(
            EvidenceService.maxFileSize + 1,
          ),
        ),
        throwsArgumentError,
      );
    });

    test('accepts a file exactly 20 MB in size', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: 'case-1',
          fileName: 'maximum.pdf',
          fileBytes: Uint8List(
            EvidenceService.maxFileSize,
          ),
        ),
        returnsNormally,
      );
    });

    test('rejects unsupported file extensions', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: 'case-1',
          fileName: 'malware.exe',
          fileBytes: Uint8List.fromList([1, 2]),
        ),
        throwsArgumentError,
      );
    });

    test('accepts uppercase file extensions', () {
      expect(
        () => EvidenceService.validateUploadInput(
          caseId: 'case-1',
          fileName: 'evidence.PDF',
          fileBytes: Uint8List.fromList([1, 2]),
        ),
        returnsNormally,
      );
    });
  });
}
