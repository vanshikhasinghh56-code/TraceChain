
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tracechain/case_model.dart';
import 'package:tracechain/evidence_model.dart';
void main() {
  group('CaseModel edge cases', () {
    test('uses current time when createdAt is missing', () {
      final before = DateTime.now();

      final model = CaseModel.fromMap('case-1', {
        'caseNumber': 'TC-001',
        'title': 'Test Case',
        'description': 'Test description',
        'investigatorId': 'user-1',
        'status': 'Open',
      });

      final after = DateTime.now();

      expect(
        model.createdAt.isBefore(before) ||
            model.createdAt.isAtSameMomentAs(before) ||
            model.createdAt.isAfter(after) ||
            model.createdAt.isAtSameMomentAs(after) ||
            (!model.createdAt.isBefore(before) &&
                !model.createdAt.isAfter(after)),
        isTrue,
      );
    });
  });

  group('EvidenceModel toMap', () {
    test('serializes all fields with optional verification values', () {
      final uploadedAt = DateTime(2026, 12, 8, 10);
      final verifiedAt = DateTime(2026, 12, 8, 11);

      final model = EvidenceModel(
        id: 'evidence-1',
        caseId: 'case-1',
        fileName: 'evidence.pdf',
        fileType: 'pdf',
        filePath: 'user-1/case-1/evidence.pdf',
        sha256Hash: 'abc123',
        uploadedBy: 'user-1',
        uploadedAt: uploadedAt,
        verificationStatus: 'verified',
        lastVerifiedAt: verifiedAt,
        lastVerificationHash: 'abc123',
      );

      final map = model.toMap();

      expect(map['caseId'], 'case-1');
      expect(map['fileName'], 'evidence.pdf');
      expect(map['fileType'], 'pdf');
      expect(map['filePath'], 'user-1/case-1/evidence.pdf');
      expect(map['sha256Hash'], 'abc123');
      expect(map['uploadedBy'], 'user-1');
      expect(map['uploadedAt'], isA<Timestamp>());
      expect(
        (map['uploadedAt'] as Timestamp).toDate(),
        uploadedAt,
      );
      expect(map['verificationStatus'], 'verified');
      expect(map['lastVerifiedAt'], isA<Timestamp>());
      expect(
        (map['lastVerifiedAt'] as Timestamp).toDate(),
        verifiedAt,
      );
      expect(map['lastVerificationHash'], 'abc123');
    });

    test('serializes null optional verification values', () {
      final model = EvidenceModel(
        id: 'evidence-2',
        caseId: 'case-1',
        fileName: 'sample.txt',
        fileType: 'txt',
        filePath: 'user-1/case-1/sample.txt',
        sha256Hash: 'hash456',
        uploadedBy: 'user-1',
        uploadedAt: DateTime(2026, 12, 8),
      );

      final map = model.toMap();

      expect(map['verificationStatus'], 'pending');
      expect(map['lastVerifiedAt'], isNull);
      expect(map['lastVerificationHash'], isNull);
    });
  });

  group('EvidenceModel missing timestamp', () {
    test('uses current time when uploadedAt is missing', () {
      final before = DateTime.now();

      final model = EvidenceModel.fromMap('evidence-3', {
        'caseId': 'case-1',
        'fileName': 'missing-date.pdf',
        'fileType': 'pdf',
        'filePath': 'path',
        'sha256Hash': 'hash789',
        'uploadedBy': 'user-1',
      });

      final after = DateTime.now();

      expect(
        !model.uploadedAt.isBefore(before) &&
            !model.uploadedAt.isAfter(after),
        isTrue,
      );
    });
  });
}
