import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class EvidencePassportScreen extends StatefulWidget {
  final String userId;
  final String caseId;
  final String evidenceId;

  const EvidencePassportScreen({
    super.key,
    required this.userId,
    required this.caseId,
    required this.evidenceId,
  });

  @override
  State<EvidencePassportScreen> createState() => _EvidencePassportScreenState();
}

class _EvidencePassportScreenState extends State<EvidencePassportScreen> {
  static const Color _background = Color(0xFF0B1220);
  static const Color _surface = Color(0xFF16243B);
  static const Color _accent = Color(0xFF20D6E5);
  static const Color _muted = Color(0xFF9EADC2);

  late final Future<DocumentSnapshot<Map<String, dynamic>>> _evidenceFuture;

  DocumentReference<Map<String, dynamic>> get evidenceReference =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('cases')
          .doc(widget.caseId)
          .collection('evidence')
          .doc(widget.evidenceId);

  @override
  void initState() {
    super.initState();
    _evidenceFuture = evidenceReference.get();
  }

  String _date(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Not available';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  bool _isVerificationEvent(Map<String, dynamic> item) {
    final action = item['action']?.toString() ?? '';

    return action == 'INTEGRITY_VERIFIED' || action == 'INTEGRITY_FAILED';
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Row(
        children: [
          Icon(icon, color: _accent, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailText(String label, String? value) {
    final displayValue = value == null || value.isEmpty
        ? 'Not available'
        : value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _accent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          SelectableText(
            displayValue,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String label, String value, IconData icon) {
    return Card(
      color: _surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: Color(0xFF34445F)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _accent, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    value.isEmpty ? 'Not available' : value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.4,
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

  Widget _verificationCard(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> events,
  ) {
    final verificationEvents = events
        .where((event) => _isVerificationEvent(event.data()))
        .toList();

    if (verificationEvents.isEmpty) {
      return _statusCard(
        title: 'PENDING',
        description: 'No integrity verification record found.',
        color: Colors.orangeAccent,
        icon: Icons.pending_outlined,
      );
    }

    // Events are already ordered newest first.
    final latest = verificationEvents.first.data();
    final action = latest['action']?.toString() ?? '';

    final isVerified = action == 'INTEGRITY_VERIFIED';

    return Card(
      color: _surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: isVerified
              ? Colors.greenAccent.withValues(alpha: 0.35)
              : Colors.redAccent.withValues(alpha: 0.35),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isVerified ? Icons.verified_rounded : Icons.error_rounded,
                  color: isVerified ? Colors.greenAccent : Colors.redAccent,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isVerified ? 'INTEGRITY VERIFIED' : 'INTEGRITY FAILED',
                    style: TextStyle(
                      color: isVerified ? Colors.greenAccent : Colors.redAccent,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _detailText('Last Verified At', _date(latest['performedAt'])),
            _detailText(
              'Verification SHA-256',
              latest['sha256Hash']?.toString(),
            ),
            _detailText('Verified By', latest['performedBy']?.toString()),
            if (latest['details'] != null)
              _detailText('Details', latest['details'].toString()),
          ],
        ),
      ),
    );
  }

  Widget _statusCard({
    required String title,
    required String description,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      color: _surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 27),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.4,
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

  Widget _custodyHistory(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> events,
  ) {
    if (events.isEmpty) {
      return _statusCard(
        title: 'NO ACTIVITY',
        description: 'No chain of custody events have been recorded.',
        color: _muted,
        icon: Icons.history,
      );
    }

    return Column(
      children: events.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value.data();

        final action = item['action']?.toString() ?? 'Activity';
        final isVerification = _isVerificationEvent(item);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isVerification
                          ? Icons.verified_user_outlined
                          : Icons.history,
                      color: _accent,
                      size: 19,
                    ),
                  ),
                  if (index != events.length - 1)
                    Container(
                      width: 2,
                      height: 65,
                      color: const Color(0xFF34445F),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  color: _surface,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: const BorderSide(color: Color(0xFF34445F)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          action.replaceAll('_', ' '),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        if (item['details'] != null) ...[
                          const SizedBox(height: 7),
                          Text(
                            item['details'].toString(),
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        _historyLine(
                          Icons.person_outline,
                          'By: ${item['performedBy'] ?? 'Unknown'}',
                        ),
                        const SizedBox(height: 5),
                        _historyLine(
                          Icons.access_time,
                          _date(item['performedAt']),
                        ),
                        if (item['sha256Hash'] != null) ...[
                          const SizedBox(height: 7),
                          _detailText('SHA-256', item['sha256Hash'].toString()),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _historyLine(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _muted, size: 14),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _loadingView() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: _accent),
          SizedBox(height: 14),
          Text('Loading evidence passport...', style: TextStyle(color: _muted)),
        ],
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              color: Colors.redAccent,
              size: 48,
            ),
            const SizedBox(height: 15),
            const Text(
              'Evidence Passport Unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Evidence record not found or access denied. '
              'Please check your authorization.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, height: 1.5),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go Back'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _accent,
                side: const BorderSide(color: _accent),
              ),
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
          'Evidence Passport',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF111D32),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: _evidenceFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _loadingView();
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              !snapshot.data!.exists ||
              snapshot.data!.data() == null) {
            return _errorView();
          }

          final data = snapshot.data!.data()!;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 30),
            children: [
              const Center(
                child: Icon(
                  Icons.verified_user_rounded,
                  color: _accent,
                  size: 54,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'SMART EVIDENCE PASSPORT',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _accent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Digital evidence identity and integrity record',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 24),

              _sectionTitle('Evidence Information', Icons.folder_outlined),
              _infoCard('Evidence ID', widget.evidenceId, Icons.fingerprint),
              _infoCard(
                'File Name',
                data['fileName']?.toString() ?? '',
                Icons.insert_drive_file_outlined,
              ),
              _infoCard(
                'File Type',
                data['fileType']?.toString() ?? '',
                Icons.description_outlined,
              ),
              _infoCard('Case ID', widget.caseId, Icons.folder_copy_outlined),
              _infoCard(
                'Uploaded By',
                data['uploadedBy']?.toString() ?? '',
                Icons.person_outline,
              ),
              _infoCard(
                'Uploaded At',
                _date(data['uploadedAt']),
                Icons.calendar_month_outlined,
              ),

              const SizedBox(height: 12),
              _sectionTitle('Original File Integrity', Icons.security),
              Card(
                color: _surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFF34445F)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lock_outline, color: _accent),
                          SizedBox(width: 9),
                          Text(
                            'Original SHA-256 Hash',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        data['sha256Hash']?.toString().isNotEmpty == true
                            ? data['sha256Hash'].toString()
                            : 'Not available',
                        style: const TextStyle(
                          color: _accent,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'This hash identifies the original uploaded file.',
                        style: TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
              _sectionTitle('Verification Details', Icons.fact_check_outlined),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: evidenceReference
                    .collection('custody_events')
                    .orderBy('performedAt', descending: true)
                    .snapshots(),
                builder: (context, eventSnapshot) {
                  if (eventSnapshot.hasError) {
                    return _statusCard(
                      title: 'HISTORY UNAVAILABLE',
                      description:
                          'Could not load verification history or access denied.',
                      color: Colors.redAccent,
                      icon: Icons.error_outline,
                    );
                  }

                  if (eventSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(color: _accent),
                      ),
                    );
                  }

                  final events = eventSnapshot.data?.docs ?? [];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _verificationCard(events),
                      const SizedBox(height: 22),
                      _sectionTitle('Chain of Custody', Icons.timeline_rounded),
                      _custodyHistory(events),
                    ],
                  );
                },
              ),

              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF102B3A),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _accent.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: _accent, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Passport information is retrieved from the '
                        'TraceChain evidence record and custody history. '
                        'Access is controlled by Firestore security rules.',
                        style: TextStyle(
                          color: Color(0xFFD1DAE8),
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
