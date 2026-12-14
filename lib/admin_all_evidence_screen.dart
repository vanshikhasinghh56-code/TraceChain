import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'evidence_model.dart';

class AdminAllEvidenceScreen extends StatefulWidget {
  const AdminAllEvidenceScreen({super.key});

  @override
  State<AdminAllEvidenceScreen> createState() => _AdminAllEvidenceScreenState();
}

class _AdminAllEvidenceScreenState extends State<AdminAllEvidenceScreen> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late final Future<String> _roleFuture = _authService.getAppRole();

  String _search = '';

  static const Color _background = Color(0xFF0B1220);
  static const Color _cardColor = Color(0xFF172840);
  static const Color _accent = Color(0xFF20D6E5);
  static const Color _muted = Color(0xFF9AAAC0);

  Color _statusColor(String status) {
    final value = status.toLowerCase();

    if (value.contains('verified')) {
      return Colors.greenAccent;
    }
    if (value.contains('failed')) {
      return Colors.redAccent;
    }
    return Colors.orangeAccent;
  }

  IconData _fileIcon(String fileType) {
    final type = fileType.toLowerCase();

    if (type.contains('pdf')) return Icons.picture_as_pdf_outlined;
    if (type.contains('image') ||
        type.contains('jpg') ||
        type.contains('png') ||
        type.contains('jpeg')) {
      return Icons.image_outlined;
    }
    if (type.contains('doc')) return Icons.description_outlined;
    return Icons.insert_drive_file_outlined;
  }

  Widget _buildStatCard(String label, int value, IconData icon, Color color) {
    return SizedBox(
      width: 155,
      child: Card(
        color: _cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color.withValues(alpha: 0.25)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 23),
              const SizedBox(height: 12),
              Text(
                value.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF173653), Color(0xFF14213A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.folder_copy_outlined,
                  color: _accent,
                  size: 27,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Evidence Repository',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Monitor evidence across all investigators',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'ADMIN CONTROL PANEL',
            style: TextStyle(
              color: _accent,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: TextField(
        onChanged: (value) {
          setState(() => _search = value.trim().toLowerCase());
        },
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search file, case, investigator or hash...',
          hintStyle: const TextStyle(color: _muted, fontSize: 13),
          prefixIcon: const Icon(Icons.search, color: _accent),
          filled: true,
          fillColor: _cardColor,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _accent),
          ),
        ),
      ),
    );
  }

  Widget _buildEvidenceCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final path = doc.reference.path.split('/');
    final ownerId = path[1];
    final caseId = path[3];

    final evidence = EvidenceModel.fromMap(doc.id, doc.data());
    final statusColor = _statusColor(evidence.verificationStatus);

    return Card(
      color: _cardColor,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    _fileIcon(evidence.fileType),
                    color: _accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        evidence.fileName.isEmpty
                            ? 'Unnamed Evidence'
                            : evidence.fileName,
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
                        evidence.fileType.isEmpty
                            ? 'Unknown file type'
                            : evidence.fileType,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    evidence.verificationStatus.replaceAll('_', ' '),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
            const SizedBox(height: 12),
            _detailRow(Icons.folder_outlined, 'Case ID', caseId),
            const SizedBox(height: 8),
            _detailRow(Icons.person_outline, 'Investigator UID', ownerId),
            const SizedBox(height: 8),
            _detailRow(
              Icons.calendar_today_outlined,
              'Uploaded',
              evidence.uploadedAt.toLocal().toString().split('.').first,
            ),
            const SizedBox(height: 8),
            _detailRow(
              Icons.fingerprint,
              'SHA-256',
              evidence.sha256Hash.isEmpty
                  ? 'Not available'
                  : evidence.sha256Hash,
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.orangeAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.orangeAccent.withValues(alpha: 0.2),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.lock_outline,
                    color: Colors.orangeAccent,
                    size: 17,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Private evidence file access is restricted to investigators.',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _muted, size: 15),
        const SizedBox(width: 8),
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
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

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_off_outlined, color: _muted, size: 52),
            SizedBox(height: 14),
            Text(
              'No evidence found',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Try another search or check back when evidence is uploaded.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _roleFuture,
      builder: (context, roleSnapshot) {
        if (roleSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _background,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (roleSnapshot.hasError || roleSnapshot.data != 'admin') {
          return const Scaffold(
            backgroundColor: _background,
            body: Center(
              child: Text(
                'Access denied. Admin only.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            title: const Text(
              'All Evidence',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: _background,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: Column(
            children: [
              _buildHeader(),
              _buildSearchField(),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _firestore.collectionGroup('evidence').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Could not load evidence:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: _accent),
                      );
                    }

                    final docs = snapshot.data?.docs ?? [];

                    final allEvidence = docs.where((doc) {
                      final path = doc.reference.path.split('/');
                      return path.length == 6 &&
                          path[0] == 'users' &&
                          path[2] == 'cases' &&
                          path[4] == 'evidence';
                    }).toList();

                    final verifiedCount = allEvidence.where((doc) {
                      final status =
                          (doc.data()['verificationStatus'] ?? 'pending')
                              .toString()
                              .toLowerCase();
                      return status.contains('verified') &&
                          !status.contains('failed');
                    }).length;

                    final pendingCount = allEvidence.where((doc) {
                      final status =
                          (doc.data()['verificationStatus'] ?? 'pending')
                              .toString()
                              .toLowerCase();
                      return status == 'pending' || status.isEmpty;
                    }).length;

                    final failedCount = allEvidence.where((doc) {
                      return (doc.data()['verificationStatus'] ?? '')
                          .toString()
                          .toLowerCase()
                          .contains('failed');
                    }).length;

                    final filtered = allEvidence.where((doc) {
                      final path = doc.reference.path.split('/');
                      final data = doc.data();

                      final searchable = [
                        data['fileName'] ?? '',
                        data['fileType'] ?? '',
                        data['caseId'] ?? '',
                        data['uploadedBy'] ?? '',
                        data['sha256Hash'] ?? '',
                        data['verificationStatus'] ?? '',
                        path[1],
                        path[3],
                      ].join(' ').toLowerCase();

                      return searchable.contains(_search);
                    }).toList();

                    filtered.sort((a, b) {
                      final aDate = a.data()['uploadedAt'];
                      final bDate = b.data()['uploadedAt'];

                      final aTime = aDate is Timestamp
                          ? aDate.toDate()
                          : DateTime(2000);
                      final bTime = bDate is Timestamp
                          ? bDate.toDate()
                          : DateTime(2000);

                      return bTime.compareTo(aTime);
                    });

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _buildStatCard(
                                'Total Evidence',
                                allEvidence.length,
                                Icons.folder_copy_outlined,
                                _accent,
                              ),
                              _buildStatCard(
                                'Verified',
                                verifiedCount,
                                Icons.verified_outlined,
                                Colors.greenAccent,
                              ),
                              _buildStatCard(
                                'Pending',
                                pendingCount,
                                Icons.pending_outlined,
                                Colors.orangeAccent,
                              ),
                              _buildStatCard(
                                'Failed',
                                failedCount,
                                Icons.gpp_bad_outlined,
                                Colors.redAccent,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                          child: Row(
                            children: [
                              const Text(
                                'Evidence Records',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${filtered.length} found',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: filtered.isEmpty
                              ? _buildEmptyState()
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    20,
                                  ),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, index) =>
                                      _buildEvidenceCard(filtered[index]),
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
