import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'case_model.dart';

class AdminAllCasesScreen extends StatefulWidget {
  const AdminAllCasesScreen({super.key});

  @override
  State<AdminAllCasesScreen> createState() => _AdminAllCasesScreenState();
}

class _AdminAllCasesScreenState extends State<AdminAllCasesScreen> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  late final Future<String> _roleFuture = _authService.getAppRole();

  String _search = '';

  static const Color _background = Color(0xFF0B1220);
  static const Color _header = Color(0xFF14213A);
  static const Color _card = Color(0xFF172840);
  static const Color _accent = Color(0xFF20D6E5);
  static const Color _border = Color(0xFF34445F);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _roleFuture,
      builder: (context, roleSnapshot) {
        if (roleSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _background,
            body: Center(child: CircularProgressIndicator(color: _accent)),
          );
        }

        if (roleSnapshot.hasError) {
          return _messageScreen(
            'Unable to verify administrator access.',
            Icons.lock_outline,
          );
        }

        if (roleSnapshot.data != 'admin') {
          return _messageScreen(
            'Access denied. Admin only.',
            Icons.gpp_bad_outlined,
          );
        }

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            title: const Text(
              'All Cases',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: _header,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestore.collectionGroup('cases').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _message(
                  'Could not load cases.\n${snapshot.error}',
                  Icons.cloud_off_outlined,
                  color: Colors.redAccent,
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: _accent),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              final cases = docs.where((doc) {
                final data = doc.data();
                final path = doc.reference.path.split('/');

                if (path.length < 4 || path[0] != 'users') {
                  return false;
                }

                final text = [
                  data['caseNumber'] ?? '',
                  data['title'] ?? '',
                  data['description'] ?? '',
                  data['investigatorId'] ?? '',
                  path[1],
                ].join(' ').toLowerCase();

                return text.contains(_search);
              }).toList();

              cases.sort((a, b) {
                final aDate = a.data()['createdAt'];
                final bDate = b.data()['createdAt'];

                final aTime = aDate is Timestamp
                    ? aDate.toDate()
                    : DateTime(2000);

                final bTime = bDate is Timestamp
                    ? bDate.toDate()
                    : DateTime(2000);

                return bTime.compareTo(aTime);
              });

              return RefreshIndicator(
                color: _accent,
                backgroundColor: _card,
                onRefresh: () async {
                  await Future<void>.delayed(const Duration(milliseconds: 400));
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 20),

                    Container(
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _accent.withValues(alpha: 0.30),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: _accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.folder_copy_outlined,
                              color: _accent,
                              size: 27,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Cases Found',
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${cases.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.trending_up,
                            color: Colors.greenAccent,
                            size: 25,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Case Records',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Monitor cases across all investigators',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _search = value.trim().toLowerCase();
                        });
                      },
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search case, investigator or UID...',
                        hintStyle: const TextStyle(
                          color: Colors.white38,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(Icons.search, color: _accent),
                        suffixIcon: _search.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _search = '');
                                },
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white60,
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: _card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: _accent,
                            width: 1.3,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 17),

                    if (cases.isEmpty)
                      _message(
                        _search.isEmpty
                            ? 'No cases found.'
                            : 'No cases match your search.',
                        Icons.folder_off_outlined,
                      )
                    else
                      ...cases.map((doc) {
                        final path = doc.reference.path.split('/');
                        final ownerId = path[1];
                        final data = doc.data();
                        final caseModel = CaseModel.fromMap(doc.id, data);

                        return _buildCaseCard(caseModel, ownerId);
                      }),

                    const SizedBox(height: 20),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF193B58), Color(0xFF14213A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _accent.withValues(alpha: 0.25)),
      ),
      child: const Row(
        children: [
          Icon(Icons.folder_open_outlined, color: _accent, size: 43),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TRACECHAIN CONTROL',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.3,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'All Cases',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Centralized investigation case monitoring',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaseCard(CaseModel caseModel, String ownerId) {
    final title = caseModel.title.isEmpty ? 'Untitled Case' : caseModel.title;

    final status = caseModel.status;
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.folder_open_outlined,
                  color: _accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(color: _border, height: 1),
          const SizedBox(height: 14),

          _detailRow(Icons.tag, 'Case Number', caseModel.caseNumber),
          const SizedBox(height: 11),
          _detailRow(Icons.person_outline, 'Investigator UID', ownerId),
          const SizedBox(height: 11),
          _detailRow(
            Icons.calendar_today_outlined,
            'Created',
            _formatDate(caseModel.createdAt),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _accent, size: 17),
        const SizedBox(width: 9),
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'closed':
      case 'completed':
        return Colors.greenAccent;
      case 'pending':
      case 'open':
        return Colors.orangeAccent;
      case 'active':
      case 'in progress':
        return _accent;
      default:
        return Colors.white70;
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');

    return '$day/$month/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _messageScreen(String message, IconData icon) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('All Cases'),
        backgroundColor: _header,
        foregroundColor: Colors.white,
      ),
      body: _message(message, icon),
    );
  }

  Widget _message(
    String message,
    IconData icon, {
    Color color = Colors.white70,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 43),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: color, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
