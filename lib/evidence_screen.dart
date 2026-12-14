import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'case_model.dart';
import 'case_service.dart';
import 'evidence_model.dart';
import 'evidence_service.dart';
import 'supabase_service.dart';
import 'custody_history_screen.dart';
import 'custody_service.dart';
import 'evidence_qr_screen.dart';
import 'evidence_qr_scanner_screen.dart';

class EvidenceScreen extends StatefulWidget {
  const EvidenceScreen({super.key});

  @override
  State<EvidenceScreen> createState() => _EvidenceScreenState();
}

class _EvidenceScreenState extends State<EvidenceScreen> {
  static const Color _background = Color(0xFF0B1220);
  static const Color _surface = Color(0xFF16243B);
  static const Color _accent = Color(0xFF20D6E5);

  String? selectedCaseId;

  final EvidenceService _evidenceService = EvidenceService();
  final CustodyService _custodyService = CustodyService();
  final TextEditingController _searchController = TextEditingController();

  late final Stream<List<CaseModel>> _casesStream;

  Stream<List<EvidenceModel>>? _currentEvidenceStream;
  String? _currentEvidenceCaseId;

  Future<Map<String, String>>? _statusFuture;
  String? _statusFutureKey;

  final Set<String> _openingFiles = {};
  final Set<String> _verifyingFiles = {};

  String _searchQuery = '';
  String _selectedFileType = 'All';
  String _selectedVerificationStatus = 'All';

  @override
  void initState() {
    super.initState();
    _casesStream = CaseService().getCases();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<List<EvidenceModel>> _getEvidenceStream(String caseId) {
    if (_currentEvidenceCaseId != caseId || _currentEvidenceStream == null) {
      _currentEvidenceCaseId = caseId;
      _currentEvidenceStream = _evidenceService.getEvidence(caseId);
      _statusFuture = null;
      _statusFutureKey = null;
    }

    return _currentEvidenceStream!;
  }

  String _normalizeFileType(String type) {
    final value = type.toLowerCase().trim();

    switch (value) {
      case 'application/pdf':
        return 'pdf';
      case 'image/jpeg':
        return 'jpg';
      case 'image/png':
        return 'png';
      case 'application/msword':
        return 'doc';
      case 'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
        return 'docx';
      case 'text/plain':
        return 'txt';
      default:
        return value.replaceAll('.', '');
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  IconData _getFileIcon(String fileType) {
    switch (_normalizeFileType(fileType)) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image_outlined;
      case 'doc':
      case 'docx':
        return Icons.description_outlined;
      case 'txt':
        return Icons.text_snippet_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Color _getFileColor(String fileType) {
    switch (_normalizeFileType(fileType)) {
      case 'pdf':
        return Colors.redAccent;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Colors.lightBlueAccent;
      case 'doc':
      case 'docx':
        return Colors.blueAccent;
      case 'txt':
        return Colors.orangeAccent;
      default:
        return _accent;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'verified':
        return Colors.greenAccent;
      case 'failed':
        return Colors.redAccent;
      default:
        return Colors.orangeAccent;
    }
  }

  Future<String> _getVerificationStatus(
    EvidenceModel evidence,
    String caseId,
  ) async {
    final snapshot = await _custodyService
        .getEvents(caseId: caseId, evidenceId: evidence.id)
        .first;

    for (final document in snapshot.docs) {
      final action = document.data()['action']?.toString();

      if (action == 'INTEGRITY_VERIFIED') {
        return 'Verified';
      }

      if (action == 'INTEGRITY_FAILED') {
        return 'Failed';
      }
    }

    return 'Pending';
  }

  Future<Map<String, String>> _getStatusFuture(
    List<EvidenceModel> evidenceList,
    String caseId,
  ) {
    final key = '$caseId:${evidenceList.map((e) => e.id).join(',')}';

    if (_statusFuture == null || _statusFutureKey != key) {
      _statusFutureKey = key;
      _statusFuture = _loadVerificationStatuses(evidenceList, caseId);
    }

    return _statusFuture!;
  }

  Future<Map<String, String>> _loadVerificationStatuses(
    List<EvidenceModel> evidenceList,
    String caseId,
  ) async {
    final results = await Future.wait(
      evidenceList.map((evidence) async {
        final status = await _getVerificationStatus(evidence, caseId);
        return MapEntry(evidence.id, status);
      }),
    );

    return Map<String, String>.fromEntries(results);
  }

  List<EvidenceModel> _filterEvidence(
    List<EvidenceModel> evidenceList,
    Map<String, String> statuses,
  ) {
    final query = _searchQuery.trim().toLowerCase();

    return evidenceList.where((evidence) {
      final matchesSearch =
          query.isEmpty ||
          evidence.fileName.toLowerCase().contains(query) ||
          evidence.id.toLowerCase().contains(query);

      final fileType = _normalizeFileType(evidence.fileType);

      final matchesFileType =
          _selectedFileType == 'All' ||
          fileType == _selectedFileType.toLowerCase();

      final verificationStatus = statuses[evidence.id] ?? 'Pending';

      final matchesStatus =
          _selectedVerificationStatus == 'All' ||
          verificationStatus.toLowerCase() ==
              _selectedVerificationStatus.toLowerCase();

      return matchesSearch && matchesFileType && matchesStatus;
    }).toList();
  }

  // OPEN EVIDENCE FILE
  Future<void> _openEvidence(EvidenceModel evidence) async {
    if (evidence.filePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Storage path not found. This may be an older evidence record.',
          ),
        ),
      );
      return;
    }

    setState(() => _openingFiles.add(evidence.id));

    try {
      final signedUrl = await SupabaseService.client.storage
          .from('evidence-files')
          .createSignedUrl(evidence.filePath, 60);

      final uri = Uri.parse(signedUrl);

      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the evidence file.')),
        );
      }
    } on StorageException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Storage error: ${error.message}')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening evidence: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _openingFiles.remove(evidence.id));
      }
    }
  }

  // VERIFY EVIDENCE INTEGRITY USING SHA-256
  Future<void> _verifyEvidence(EvidenceModel evidence, String caseId) async {
    if (evidence.sha256Hash.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Original SHA-256 hash is not available.'),
        ),
      );
      return;
    }

    setState(() => _verifyingFiles.add(evidence.id));

    try {
      final selectedFile = await FilePicker.pickFile(type: FileType.any);

      if (!mounted) return;
      if (selectedFile == null) return;

      final bytes = await selectedFile.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('Selected file is empty or could not be read.');
      }

      final calculatedHash = sha256.convert(bytes).toString();

      final isVerified =
          calculatedHash.toLowerCase() ==
          evidence.sha256Hash.trim().toLowerCase();

      final action = isVerified ? 'INTEGRITY_VERIFIED' : 'INTEGRITY_FAILED';

      final details = isVerified
          ? 'Integrity verification successful. '
                'Selected file: ${selectedFile.name}. '
                'SHA-256 hash matches the originally recorded hash.'
          : 'Integrity verification failed. '
                'Selected file: ${selectedFile.name}. '
                'SHA-256 hash does not match the originally recorded hash.';

      await _custodyService.addEvent(
        caseId: caseId,
        evidenceId: evidence.id,
        action: action,
        details: details,
        sha256Hash: calculatedHash,
      );

      _statusFuture = null;
      _statusFutureKey = null;

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: isVerified
              ? Colors.green.shade700
              : Colors.red.shade700,
          content: Text(
            isVerified
                ? 'Integrity Verified! SHA-256 hashes match.'
                : 'Integrity Failed! SHA-256 hashes do not match.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Verification error: $error')));
      }
    } finally {
      if (mounted) {
        setState(() => _verifyingFiles.remove(evidence.id));
      }
    }
  }

  void _openCustodyHistory(EvidenceModel evidence, String caseId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CustodyHistoryScreen(caseId: caseId, evidenceId: evidence.id),
      ),
    );
  }

  void _openEvidenceQr(EvidenceModel evidence, String caseId) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please login first.')));
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EvidenceQrScreen(
          userId: user.uid,
          caseId: caseId,
          evidenceId: evidence.id,
        ),
      ),
    );
  }

  void _openQrScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EvidenceQrScannerScreen()),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 9),
            Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(Map<String, String> statuses) {
    final verified = statuses.values
        .where((status) => status == 'Verified')
        .length;
    final failed = statuses.values.where((status) => status == 'Failed').length;
    final pending = statuses.length - verified - failed;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          _buildSummaryCard(
            title: 'Verified',
            count: verified,
            icon: Icons.verified_outlined,
            color: Colors.greenAccent,
          ),
          const SizedBox(width: 9),
          _buildSummaryCard(
            title: 'Pending',
            count: pending,
            icon: Icons.pending_outlined,
            color: Colors.orangeAccent,
          ),
          const SizedBox(width: 9),
          _buildSummaryCard(
            title: 'Failed',
            count: failed,
            icon: Icons.gpp_bad_outlined,
            color: Colors.redAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Find Evidence',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 9),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) {
              setState(() => _searchQuery = value);
            },
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search file name or evidence ID...',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: _accent),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white70),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: _surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedFileType,
                  dropdownColor: _surface,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    labelText: 'File Type',
                    labelStyle: const TextStyle(color: _accent, fontSize: 12),
                    filled: true,
                    fillColor: _surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Files')),
                    DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                    DropdownMenuItem(value: 'jpg', child: Text('JPG / JPEG')),
                    DropdownMenuItem(value: 'png', child: Text('PNG')),
                    DropdownMenuItem(value: 'doc', child: Text('DOC')),
                    DropdownMenuItem(value: 'docx', child: Text('DOCX')),
                    DropdownMenuItem(value: 'txt', child: Text('TXT')),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedFileType = value ?? 'All');
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedVerificationStatus,
                  dropdownColor: _surface,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    labelText: 'Verification',
                    labelStyle: const TextStyle(color: _accent, fontSize: 12),
                    filled: true,
                    fillColor: _surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Status')),
                    DropdownMenuItem(
                      value: 'Verified',
                      child: Text('Verified'),
                    ),
                    DropdownMenuItem(value: 'Failed', child: Text('Failed')),
                    DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedVerificationStatus = value ?? 'All';
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    bool primary = false,
    bool loading = false,
  }) {
    if (primary) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: loading
            ? const SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _background,
                ),
              )
            : Icon(icon, size: 17),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: _background,
          disabledBackgroundColor: _accent.withValues(alpha: 0.35),
          disabledForegroundColor: _background,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: _accent,
        side: const BorderSide(color: _accent),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildEvidenceCard(
    EvidenceModel evidence,
    String caseId,
    String verificationStatus,
  ) {
    final isOpening = _openingFiles.contains(evidence.id);
    final isVerifying = _verifyingFiles.contains(evidence.id);
    final fileColor = _getFileColor(evidence.fileType);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: fileColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getFileIcon(evidence.fileType),
                  color: fileColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      evidence.fileName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _normalizeFileType(evidence.fileType).toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              _buildStatusBadge(verificationStatus),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 12),
          _buildDetailRow(Icons.fingerprint, 'Evidence ID', evidence.id),
          const SizedBox(height: 8),
          _buildDetailRow(
            Icons.calendar_today_outlined,
            'Uploaded',
            _formatDate(evidence.uploadedAt),
          ),
          const SizedBox(height: 14),
          const Text(
            'SHA-256 Integrity Hash',
            style: TextStyle(
              color: _accent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white10),
            ),
            child: SelectableText(
              evidence.sha256Hash.isEmpty
                  ? 'Hash not available'
                  : evidence.sha256Hash,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildActionButton(
                label: isOpening ? 'Opening...' : 'Open Evidence',
                icon: Icons.open_in_new,
                primary: true,
                loading: isOpening,
                onPressed: isOpening || isVerifying
                    ? null
                    : () => _openEvidence(evidence),
              ),
              _buildActionButton(
                label: isVerifying ? 'Verifying...' : 'Verify',
                icon: Icons.verified_outlined,
                loading: isVerifying,
                onPressed: isVerifying || isOpening
                    ? null
                    : () => _verifyEvidence(evidence, caseId),
              ),
              _buildActionButton(
                label: 'Generate QR',
                icon: Icons.qr_code_2,
                onPressed: isOpening || isVerifying
                    ? null
                    : () => _openEvidenceQr(evidence, caseId),
              ),
              _buildActionButton(
                label: 'Custody History',
                icon: Icons.history,
                onPressed: isOpening || isVerifying
                    ? null
                    : () => _openCustodyHistory(evidence, caseId),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: Colors.white38),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _accent.withValues(alpha: 0.75), size: 58),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'Evidence Records',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF111D32),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Scan Evidence QR',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: _openQrScanner,
          ),
        ],
      ),
      body: StreamBuilder<List<CaseModel>>(
        stream: _casesStream,
        builder: (context, caseSnapshot) {
          if (caseSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }

          if (caseSnapshot.hasError) {
            return _buildEmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Unable to Load Cases',
              message:
                  'Please check your connection and try again.\n${caseSnapshot.error}',
            );
          }

          final cases = caseSnapshot.data ?? [];

          if (cases.isEmpty) {
            return _buildEmptyState(
              icon: Icons.folder_open_outlined,
              title: 'No Cases Found',
              message:
                  'Please create a case first. Evidence will appear here after upload.',
            );
          }

          final validSelectedId = cases.any(
            (item) => item.id == selectedCaseId,
          );

          final activeCaseId = validSelectedId
              ? selectedCaseId!
              : cases.first.id;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Investigation Case',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 9),
                    DropdownButtonFormField<String>(
                      initialValue: activeCaseId,
                      dropdownColor: _surface,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.folder_outlined,
                          color: _accent,
                        ),
                        labelText: 'Select Investigation Case',
                        labelStyle: const TextStyle(color: _accent),
                        filled: true,
                        fillColor: _surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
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
                      onChanged: (value) {
                        setState(() {
                          selectedCaseId = value;
                          _searchController.clear();
                          _searchQuery = '';
                          _selectedFileType = 'All';
                          _selectedVerificationStatus = 'All';
                        });
                      },
                    ),
                  ],
                ),
              ),
              _buildSearchAndFilters(),
              Expanded(
                child: StreamBuilder<List<EvidenceModel>>(
                  stream: _getEvidenceStream(activeCaseId),
                  builder: (context, evidenceSnapshot) {
                    if (evidenceSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: _accent),
                      );
                    }

                    if (evidenceSnapshot.hasError) {
                      return _buildEmptyState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Unable to Load Evidence',
                        message: 'Please try again.\n${evidenceSnapshot.error}',
                      );
                    }

                    final evidenceList = evidenceSnapshot.data ?? [];

                    if (evidenceList.isEmpty) {
                      return _buildEmptyState(
                        icon: Icons.folder_open_outlined,
                        title: 'No Evidence Found',
                        message:
                            'Uploaded evidence for this case will appear here.',
                      );
                    }

                    return FutureBuilder<Map<String, String>>(
                      future: _getStatusFuture(evidenceList, activeCaseId),
                      builder: (context, statusSnapshot) {
                        if (statusSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(color: _accent),
                          );
                        }

                        if (statusSnapshot.hasError) {
                          return _buildEmptyState(
                            icon: Icons.error_outline,
                            title: 'Status Loading Failed',
                            message:
                                'Could not load verification status: ${statusSnapshot.error}',
                          );
                        }

                        final statuses = statusSnapshot.data ?? {};
                        final filteredEvidence = _filterEvidence(
                          evidenceList,
                          statuses,
                        );

                        return Column(
                          children: [
                            _buildSummary(statuses),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 3, 18, 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.list_alt,
                                    color: _accent,
                                    size: 17,
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      'Showing ${filteredEvidence.length} of ${evidenceList.length} evidence files',
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: filteredEvidence.isEmpty
                                  ? _buildEmptyState(
                                      icon: Icons.search_off,
                                      title: 'No Matching Evidence',
                                      message:
                                          'Try another search term or change the selected filters.',
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        20,
                                      ),
                                      itemCount: filteredEvidence.length,
                                      itemBuilder: (context, index) {
                                        final evidence =
                                            filteredEvidence[index];

                                        return _buildEvidenceCard(
                                          evidence,
                                          activeCaseId,
                                          statuses[evidence.id] ?? 'Pending',
                                        );
                                      },
                                    ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
