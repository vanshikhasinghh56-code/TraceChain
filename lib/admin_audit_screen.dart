import 'package:flutter/material.dart';

import 'admin_audit_service.dart';

class AdminAuditScreen extends StatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  static const Color _background = Color(0xFF0B1220);
  static const Color _card = Color(0xFF172840);
  static const Color _accent = Color(0xFF20D6E5);
  static const Color _muted = Color(0xFF9AAAC0);

  late final Stream<List<AdminAuditRecord>> _auditStream = AdminAuditService()
      .getAuditRecords();

  String _search = '';
  String _selectedFilter = 'All';

  final List<String> _filters = [
    'All',
    'Cases',
    'Evidence',
    'Verification',
    'Other',
  ];

  Color _actionColor(String action) {
    switch (action.toUpperCase()) {
      case 'CASE_CREATED':
      case 'EVIDENCE_UPLOADED':
        return Colors.blueAccent;
      case 'INTEGRITY_VERIFIED':
        return Colors.greenAccent;
      case 'INTEGRITY_FAILED':
        return Colors.redAccent;
      default:
        return Colors.orangeAccent;
    }
  }

  IconData _actionIcon(String action) {
    switch (action.toUpperCase()) {
      case 'CASE_CREATED':
        return Icons.create_new_folder_outlined;
      case 'EVIDENCE_UPLOADED':
        return Icons.upload_file_outlined;
      case 'INTEGRITY_VERIFIED':
        return Icons.verified_user_outlined;
      case 'INTEGRITY_FAILED':
        return Icons.gpp_bad_outlined;
      default:
        return Icons.history;
    }
  }

  bool _matchesFilter(AdminAuditRecord record) {
    final action = record.action.toUpperCase();

    switch (_selectedFilter) {
      case 'Cases':
        return action.startsWith('CASE_');
      case 'Evidence':
        return action == 'EVIDENCE_UPLOADED';
      case 'Verification':
        return action == 'INTEGRITY_VERIFIED' || action == 'INTEGRITY_FAILED';
      case 'Other':
        return !action.startsWith('CASE_') &&
            action != 'EVIDENCE_UPLOADED' &&
            action != 'INTEGRITY_VERIFIED' &&
            action != 'INTEGRITY_FAILED';
      default:
        return true;
    }
  }

  bool _matchesSearch(AdminAuditRecord record) {
    if (_search.isEmpty) return true;

    final searchable = [
      record.action,
      record.title,
      record.details,
      record.actor,
      record.actorUid,
      record.caseId,
      record.evidenceId,
      record.sha256Hash,
    ].join(' ').toLowerCase();

    return searchable.contains(_search);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Date unavailable';

    final local = date.toLocal();

    String two(int value) => value.toString().padLeft(2, '0');

    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.policy_outlined, color: _accent, size: 29),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Audit & Security Trail',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Review recorded activities across TraceChain',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, int value, IconData icon, Color color) {
    return SizedBox(
      width: 145,
      child: Card(
        color: _card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: color.withValues(alpha: 0.25)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 10),
              Text(
                value.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: TextField(
        onChanged: (value) {
          setState(() => _search = value.trim().toLowerCase());
        },
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search action, actor, case, evidence or hash...',
          hintStyle: const TextStyle(color: _muted, fontSize: 12),
          prefixIcon: const Icon(Icons.search, color: _accent),
          filled: true,
          fillColor: _card,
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

  Widget _buildFilters() {
    return SizedBox(
      height: 43,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final selected = _selectedFilter == filter;

          return ChoiceChip(
            label: Text(filter),
            selected: selected,
            onSelected: (_) {
              setState(() => _selectedFilter = filter);
            },
            selectedColor: _accent.withValues(alpha: 0.18),
            backgroundColor: _card,
            labelStyle: TextStyle(
              color: selected ? _accent : Colors.white70,
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
            side: BorderSide(
              color: selected
                  ? _accent.withValues(alpha: 0.55)
                  : Colors.white12,
            ),
            showCheckmark: false,
          );
        },
      ),
    );
  }

  Widget _buildRecordCard(AdminAuditRecord record) {
    final color = _actionColor(record.action);

    return Card(
      color: _card,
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
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _actionIcon(record.action),
                    color: color,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.action.replaceAll('_', ' '),
                        style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(record.timestamp),
                        style: const TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.lock_outline, color: Colors.white38, size: 17),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              record.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (record.details.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                record.details,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
            const Divider(color: Colors.white12, height: 24),
            _info('Actor', record.actor),
            _info('Actor UID', record.actorUid),
            _info(
              'Case ID',
              record.caseId.isEmpty ? 'Not available' : record.caseId,
            ),
            _info(
              'Evidence ID',
              record.evidenceId.isEmpty ? 'Not applicable' : record.evidenceId,
            ),
            if (record.sha256Hash.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'SHA-256 HASH',
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                  letterSpacing: 1,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: SelectableText(
                  record.sha256Hash,
                  style: const TextStyle(color: _accent, fontSize: 11),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ),
          Expanded(
            child: SelectableText(
              value.isEmpty ? 'Not available' : value,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required String title, required String message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.fact_check_outlined, color: _accent, size: 54),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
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
          'Admin Audit Monitoring',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF14213A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<List<AdminAuditRecord>>(
        stream: _auditStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Text(
                  'Unable to load audit records:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }

          final records = snapshot.data ?? [];

          final verifiedCount = records
              .where(
                (record) => record.action.toUpperCase() == 'INTEGRITY_VERIFIED',
              )
              .length;

          final failedCount = records
              .where(
                (record) => record.action.toUpperCase() == 'INTEGRITY_FAILED',
              )
              .length;

          final filteredRecords = records
              .where(_matchesFilter)
              .where(_matchesSearch)
              .toList();

          return Column(
            children: [
              _buildHeader(),
              _buildSearch(),
              _buildFilters(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 13),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildStat(
                      'Total Activities',
                      records.length,
                      Icons.history,
                      _accent,
                    ),
                    _buildStat(
                      'Verified',
                      verifiedCount,
                      Icons.verified_outlined,
                      Colors.greenAccent,
                    ),
                    _buildStat(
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
                      'Activity Records',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${filteredRecords.length} shown',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: records.isEmpty
                    ? _buildEmptyState(
                        title: 'No audit records found',
                        message:
                            'Case, evidence and custody activities will appear here.',
                      )
                    : filteredRecords.isEmpty
                    ? _buildEmptyState(
                        title: 'No matching activities',
                        message:
                            'Try changing the search text or selected filter.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                        itemCount: filteredRecords.length,
                        itemBuilder: (context, index) =>
                            _buildRecordCard(filteredRecords[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
