import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import 'case_model.dart';
import 'case_service.dart';
import 'evidence_service.dart';

class UploadEvidenceScreen extends StatefulWidget {
  const UploadEvidenceScreen({super.key});

  @override
  State<UploadEvidenceScreen> createState() => _UploadEvidenceScreenState();
}

class _UploadEvidenceScreenState extends State<UploadEvidenceScreen> {
  static const Color _background = Color(0xFF0B1220);
  static const Color _card = Color(0xFF16243B);
  static const Color _accent = Color(0xFF20D6E5);
  static const Color _muted = Color(0xFF9BAAC0);

  String? selectedCaseId;
  bool isUploading = false;
  String? selectedFileName;
  String? generatedHash;

  final EvidenceService _evidenceService = EvidenceService();

  Future<void> _pickAndUploadFile() async {
    if (selectedCaseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a case first.')),
      );
      return;
    }

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx', 'txt'],
      );

      if (files.isEmpty) return;

      final file = files.first;
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('Selected file is empty or could not be read.');
      }

      if (bytes.lengthInBytes > 20 * 1024 * 1024) {
        throw Exception('File size must be below 20 MB.');
      }

      if (!mounted) return;

      setState(() {
        isUploading = true;
        selectedFileName = file.name;
        generatedHash = null;
      });

      final result = await _evidenceService.createEvidence(
        caseId: selectedCaseId!,
        fileName: file.name,
        fileType: file.extension ?? 'unknown',
        fileBytes: bytes,
      );

      if (!mounted) return;

      setState(() {
        generatedHash = result.sha256Hash;
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Evidence saved successfully! ID: ${result.evidenceId}',
          ),
          backgroundColor: const Color(0xFF16876F),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _accent, size: 19),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String subtitle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _accent, size: 21),
            const SizedBox(height: 9),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cloud_upload_rounded,
              size: 43,
              color: _accent,
            ),
          ),
          const SizedBox(height: 17),
          const Text(
            'Select Digital Evidence',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a file from your device to securely\n'
            'save it with its integrity hash.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.insert_drive_file_outlined,
                      color: _accent,
                      size: 17,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'PDF  •  JPG  •  PNG  •  DOC  •  DOCX  •  TXT',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 7),
                Text(
                  'Maximum file size: 20 MB',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          if (selectedFileName != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _accent.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: _accent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      selectedFileName!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  const Icon(
                    Icons.check_circle,
                    color: Colors.greenAccent,
                    size: 19,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 51,
            child: ElevatedButton.icon(
              onPressed: isUploading ? null : _pickAndUploadFile,
              icon: Icon(
                isUploading ? Icons.hourglass_top : Icons.upload_file_rounded,
              ),
              label: Text(
                isUploading
                    ? 'Processing Evidence...'
                    : 'Choose and Save Evidence',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.black,
                disabledBackgroundColor: _accent.withValues(alpha: 0.35),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (isUploading) ...[
            const SizedBox(height: 17),
            const LinearProgressIndicator(
              color: _accent,
              backgroundColor: Colors.white12,
            ),
            const SizedBox(height: 8),
            const Text(
              'Please wait while your evidence is being processed.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHashCard() {
    if (generatedHash == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_rounded, color: Colors.greenAccent, size: 20),
              SizedBox(width: 9),
              Text(
                'Evidence Saved Successfully',
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          const Text(
            'SHA-256 INTEGRITY HASH',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 9),
          SelectableText(
            generatedHash!,
            style: const TextStyle(color: _accent, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: 10),
          const Text(
            'Keep this hash as the integrity reference for this evidence.',
            style: TextStyle(color: _muted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF111D32),
        title: const Text(
          'Upload Evidence',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<List<CaseModel>>(
        stream: CaseService().getCases(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load cases',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _muted),
                    ),
                  ],
                ),
              ),
            );
          }

          final cases = snapshot.data ?? [];

          if (cases.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.folder_open_outlined,
                      size: 58,
                      color: _accent,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No Investigation Cases Found',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Create an investigation case before uploading evidence.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _muted, height: 1.5),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Go Back'),
                      style: OutlinedButton.styleFrom(foregroundColor: _accent),
                    ),
                  ],
                ),
              ),
            );
          }

          final validSelectedId = cases.any(
            (item) => item.id == selectedCaseId,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF183B53), Color(0xFF16243B)],
                    ),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SECURE EVIDENCE MANAGEMENT',
                        style: TextStyle(
                          color: _accent,
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 9),
                      Text(
                        'Upload & Protect Evidence',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Attach digital files to an investigation and '
                        'maintain their integrity using SHA-256.',
                        style: TextStyle(
                          color: Colors.white70,
                          height: 1.5,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  'Select Investigation Case',
                  Icons.folder_outlined,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: validSelectedId ? selectedCaseId : null,
                  dropdownColor: _card,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Choose a case',
                    hintStyle: const TextStyle(color: _muted),
                    prefixIcon: const Icon(Icons.folder_open, color: _accent),
                    filled: true,
                    fillColor: _card,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 16,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _accent),
                    ),
                  ),
                  items: cases.map((caseItem) {
                    return DropdownMenuItem<String>(
                      value: caseItem.id,
                      child: Text(
                        caseItem.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: isUploading
                      ? null
                      : (value) {
                          setState(() {
                            selectedCaseId = value;
                            generatedHash = null;
                            selectedFileName = null;
                          });
                        },
                ),
                const SizedBox(height: 25),
                _buildSectionTitle('Evidence File', Icons.attach_file_rounded),
                const SizedBox(height: 12),
                _buildUploadCard(),
                const SizedBox(height: 16),
                _buildHashCard(),
                const SizedBox(height: 22),
                Row(
                  children: [
                    _buildInfoTile(
                      Icons.lock_outline,
                      'Secure Storage',
                      'Private evidence storage',
                    ),
                    const SizedBox(width: 12),
                    _buildInfoTile(
                      Icons.fingerprint,
                      'SHA-256',
                      'Integrity fingerprint',
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
