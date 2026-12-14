
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'evidence_model.dart';
import 'supabase_service.dart';
import 'custody_service.dart';

class EvidenceUploadResult {
  final String evidenceId;
  final String sha256Hash;

  const EvidenceUploadResult({
    required this.evidenceId,
    required this.sha256Hash,
  });
}

class EvidenceService {
  static const int maxFileSize = 20 * 1024 * 1024;

  static const Set<String> allowedExtensions = {
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'doc',
    'docx',
    'txt',
  };

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final CustodyService _custodyService = CustodyService();

  // Validate evidence upload input independently.
  static void validateUploadInput({
    required String caseId,
    required String fileName,
    required Uint8List fileBytes,
  }) {
    if (caseId.trim().isEmpty) {
      throw ArgumentError('Case ID cannot be empty.');
    }

    if (fileName.trim().isEmpty) {
      throw ArgumentError('File name cannot be empty.');
    }

    if (fileBytes.isEmpty) {
      throw ArgumentError('Selected file is empty.');
    }

    if (fileBytes.length > maxFileSize) {
      throw ArgumentError('File size cannot exceed 20 MB.');
    }

    final cleanFileName = fileName.trim();

    final extension = cleanFileName.contains('.')
        ? cleanFileName.split('.').last.toLowerCase()
        : '';

    if (!allowedExtensions.contains(extension)) {
      throw ArgumentError('Unsupported evidence file type.');
    }
  }

  // Calculate SHA-256 hash independently.
  static String calculateSha256(Uint8List fileBytes) {
    return sha256.convert(fileBytes).toString();
  }

  // Create evidence and upload it to private storage.
  Future<EvidenceUploadResult> createEvidence({
    required String caseId,
    required String fileName,
    required String fileType,
    required Uint8List fileBytes,
  }) async {
    // Authentication validation.
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    // Centralized upload validation.
    validateUploadInput(
      caseId: caseId,
      fileName: fileName,
      fileBytes: fileBytes,
    );

    final cleanCaseId = caseId.trim();
    final cleanFileName = fileName.trim();

    final extension = cleanFileName.split('.').last.toLowerCase();

    // Generate SHA-256 only once.
    final hash = calculateSha256(fileBytes);

    final evidenceCollection = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cases')
        .doc(cleanCaseId)
        .collection('evidence');

    final document = evidenceCollection.doc();

    // Sanitize filename for storage path.
    final safeFileName = cleanFileName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );

    final storagePath =
        '${user.uid}/$cleanCaseId/${document.id}_$safeFileName';

    bool storageUploadAttempted = false;
    bool metadataWriteAttempted = false;

    try {
      // Upload file to private Supabase Storage.
      storageUploadAttempted = true;

      await SupabaseService.client.storage
          .from('evidence-files')
          .uploadBinary(
            storagePath,
            fileBytes,
            fileOptions: FileOptions(
              contentType: _getMimeType(cleanFileName),
              upsert: false,
            ),
          );

      // Save evidence metadata in Firestore.
      metadataWriteAttempted = true;

      await document.set({
        'caseId': cleanCaseId,
        'fileName': cleanFileName,
        'fileType': extension,
        'filePath': storagePath,
        'sha256Hash': hash,
        'uploadedBy': user.uid,
        'uploadedAt': FieldValue.serverTimestamp(),
      });

      // Save Chain of Custody event.
      await _custodyService.addEvent(
        caseId: cleanCaseId,
        evidenceId: document.id,
        action: 'EVIDENCE_UPLOADED',
        details: 'Evidence file uploaded: $cleanFileName',
        sha256Hash: hash,
      );

      // Return evidence ID and exact SHA-256 hash.
      return EvidenceUploadResult(
        evidenceId: document.id,
        sha256Hash: hash,
      );
    } catch (error) {
      // Best-effort Firestore metadata rollback.
      if (metadataWriteAttempted) {
        try {
          await document.delete();
        } catch (_) {
          // Preserve original error.
        }
      }

      // Best-effort Supabase storage cleanup.
      if (storageUploadAttempted) {
        try {
          await SupabaseService.client.storage
              .from('evidence-files')
              .remove([storagePath]);
        } catch (_) {
          // Preserve original error.
        }
      }

      rethrow;
    }
  }

  // Get evidence records for a case.
  Stream<List<EvidenceModel>> getEvidence(String caseId) {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final cleanCaseId = caseId.trim();

    if (cleanCaseId.isEmpty) {
      throw Exception('Case ID cannot be empty.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cases')
        .doc(cleanCaseId)
        .collection('evidence')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => EvidenceModel.fromMap(
                  doc.id,
                  doc.data(),
                ),
              )
              .toList(),
        );
  }

  // Get MIME type from file extension.
  String _getMimeType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return 'application/pdf';

      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';

      case 'png':
        return 'image/png';

      case 'doc':
        return 'application/msword';

      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

      case 'txt':
        return 'text/plain';

      default:
        return 'application/octet-stream';
    }
  }
}
