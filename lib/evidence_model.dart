
import 'package:cloud_firestore/cloud_firestore.dart';

class EvidenceModel {
  final String id;
  final String caseId;
  final String fileName;
  final String fileType;
  final String filePath;
  final String sha256Hash;
  final String uploadedBy;
  final DateTime uploadedAt;
  final String verificationStatus;
  final DateTime? lastVerifiedAt;
  final String? lastVerificationHash;

  EvidenceModel({
    required this.id,
    required this.caseId,
    required this.fileName,
    required this.fileType,
    required this.filePath,
    required this.sha256Hash,
    required this.uploadedBy,
    required this.uploadedAt,
    this.verificationStatus = 'pending',
    this.lastVerifiedAt,
    this.lastVerificationHash,
  });

  Map<String, dynamic> toMap() {
    return {
      'caseId': caseId,
      'fileName': fileName,
      'fileType': fileType,
      'filePath': filePath,
      'sha256Hash': sha256Hash,
      'uploadedBy': uploadedBy,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'verificationStatus': verificationStatus,
      'lastVerifiedAt': lastVerifiedAt == null
          ? null
          : Timestamp.fromDate(lastVerifiedAt!),
      'lastVerificationHash': lastVerificationHash,
    };
  }

  factory EvidenceModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    final uploaded = map['uploadedAt'];
    final verified = map['lastVerifiedAt'];

    return EvidenceModel(
      id: id,
      caseId: map['caseId'] as String? ?? '',
      fileName: map['fileName'] as String? ?? '',
      fileType: map['fileType'] as String? ?? '',
      filePath: map['filePath'] as String? ?? '',
      sha256Hash: map['sha256Hash'] as String? ?? '',
      uploadedBy: map['uploadedBy'] as String? ?? '',
      uploadedAt: uploaded is Timestamp
          ? uploaded.toDate()
          : uploaded is DateTime
              ? uploaded
              : DateTime.now(),
      verificationStatus:
          map['verificationStatus'] as String? ?? 'pending',
      lastVerifiedAt: verified is Timestamp
          ? verified.toDate()
          : verified is DateTime
              ? verified
              : null,
      lastVerificationHash:
          map['lastVerificationHash'] as String?,
    );
  }
}
