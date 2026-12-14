import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracechain/case_model.dart';
import 'package:tracechain/evidence_model.dart';

void main() {
  group('CaseModel tests', () {
    test('toMap should preserve all case fields', () {
      final createdAt = DateTime(2026, 12, 8, 10, 30);

      final model = CaseModel(
        id: 'case-001',
        caseNumber: 'TC-12345',
        title: 'Test Case',
        description: 'Test description',
        investigatorId: 'user-001',
        status: 'Open',
        createdAt: createdAt,
      );

      final map = model.toMap();

      expect(map['caseNumber'], 'TC-12345');
      expect(map['title'], 'Test Case');
      expect(map['description'], 'Test description');
      expect(map['investigatorId'], 'user-001');
      expect(map['status'], 'Open');
      expect(map['createdAt'], createdAt);
    });

    test('fromMap should correctly restore a case', () {
      final createdAt = DateTime(2026, 12, 8, 10, 30);

      final model = CaseModel.fromMap('case-001', {
        'caseNumber': 'TC-12345',
        'title': 'Test Case',
        'description': 'Test description',
        'investigatorId': 'user-001',
        'status': 'Open',
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(model.id, 'case-001');
      expect(model.caseNumber, 'TC-12345');
      expect(model.title, 'Test Case');
      expect(model.investigatorId, 'user-001');
      expect(model.status, 'Open');
      expect(model.createdAt, createdAt);
    });
  });

  group('EvidenceModel tests', () {
    test('fromMap should correctly restore evidence details', () {
      final uploadedAt = DateTime(2026, 12, 8, 11, 0);
      final verifiedAt = DateTime(2026, 12, 8, 11, 30);

      final model = EvidenceModel.fromMap('evidence-001', {
        'caseId': 'case-001',
        'fileName': 'evidence.pdf',
        'fileType': 'pdf',
        'filePath': 'user-001/case-001/evidence.pdf',
        'sha256Hash': 'abc123',
        'uploadedBy': 'user-001',
        'uploadedAt': Timestamp.fromDate(uploadedAt),
        'verificationStatus': 'VERIFIED',
        'lastVerifiedAt': Timestamp.fromDate(verifiedAt),
        'lastVerificationHash': 'abc123',
      });

      expect(model.id, 'evidence-001');
      expect(model.caseId, 'case-001');
      expect(model.fileName, 'evidence.pdf');
      expect(model.fileType, 'pdf');
      expect(model.filePath, 'user-001/case-001/evidence.pdf');
      expect(model.sha256Hash, 'abc123');
      expect(model.uploadedBy, 'user-001');
      expect(model.uploadedAt, uploadedAt);
      expect(model.verificationStatus, 'VERIFIED');
      expect(model.lastVerifiedAt, verifiedAt);
      expect(model.lastVerificationHash, 'abc123');
    });

    test('fromMap should apply defaults for missing optional fields', () {
      final uploadedAt = DateTime(2026, 12, 8, 12, 0);

      final model = EvidenceModel.fromMap('evidence-002', {
        'uploadedAt': Timestamp.fromDate(uploadedAt),
      });

      expect(model.id, 'evidence-002');
      expect(model.caseId, '');
      expect(model.fileName, '');
      expect(model.verificationStatus, 'pending');
      expect(model.lastVerifiedAt, isNull);
      expect(model.lastVerificationHash, isNull);
    });

    test('fromMap should accept DateTime values', () {
      final uploadedAt = DateTime(2026, 12, 8, 13, 0);
      final verifiedAt = DateTime(2026, 12, 8, 13, 30);

      final model = EvidenceModel.fromMap('evidence-003', {
        'uploadedAt': uploadedAt,
        'lastVerifiedAt': verifiedAt,
      });

      expect(model.uploadedAt, uploadedAt);
      expect(model.lastVerifiedAt, verifiedAt);
    });
  });
}
