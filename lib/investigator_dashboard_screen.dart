import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'dashboard_stats_service.dart';
import 'dashboard_activity_service.dart';

const Color _background = Color(0xFF0B1220);
const Color _header = Color(0xFF14213A);
const Color _accent = Color(0xFF20D6E5);
const Color _border = Color(0xFF34445F);

class InvestigatorDashboardScreen extends StatefulWidget {
  final String investigatorId;
  final String investigatorEmail;

  const InvestigatorDashboardScreen({
    super.key,
    required this.investigatorId,
    required this.investigatorEmail,
  });

  @override
  State<InvestigatorDashboardScreen> createState() =>
      _InvestigatorDashboardScreenState();
}

class _InvestigatorDashboardScreenState
    extends State<InvestigatorDashboardScreen> {
  final AuthService _authService = AuthService();
  final DashboardStatsService _statsService = DashboardStatsService();
  final DashboardActivityService _activityService = DashboardActivityService();

  late final Future<String> _roleFuture;

  Stream<int>? _casesStream;
  Stream<VerificationCounts>? _countsStream;
  Stream<List<DashboardActivity>>? _activityStream;

  bool _streamsInitialized = false;

  void _initializeStreams() {
    if (_streamsInitialized) return;

    _casesStream = _statsService.getTotalCasesCount(
      userId: widget.investigatorId,
    );

    _countsStream = _statsService.getVerificationCounts(
      userId: widget.investigatorId,
    );

    _activityStream = _activityService.getRecentActivities(
      userId: widget.investigatorId,
      limit: 10,
    );

    _streamsInitialized = true;
  }

  @override
  void initState() {
    super.initState();
    _roleFuture = _authService.getAppRole();
  }

  Widget _metricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: 155,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 27),
              const SizedBox(height: 15),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverview() {
    return StreamBuilder<int>(
      stream: _casesStream,
      builder: (context, caseSnapshot) {
        return StreamBuilder<VerificationCounts>(
          stream: _countsStream,
          builder: (context, countSnapshot) {
            final counts = countSnapshot.data;

            final caseValue = caseSnapshot.hasError
                ? '!'
                : caseSnapshot.hasData
                ? '${caseSnapshot.data}'
                : '...';

            final totalValue = countSnapshot.hasError
                ? '!'
                : counts == null
                ? '...'
                : '${counts.total}';

            final verifiedValue = countSnapshot.hasError
                ? '!'
                : counts == null
                ? '...'
                : '${counts.verified}';

            final pendingValue = countSnapshot.hasError
                ? '!'
                : counts == null
                ? '...'
                : '${counts.pending}';

            final failedValue = countSnapshot.hasError
                ? '!'
                : counts == null
                ? '...'
                : '${counts.failed}';

            if (caseSnapshot.hasError || countSnapshot.hasError) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Unable to load investigator statistics. '
                    'Check administrator access and Firestore rules.',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              );
            }

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _metricCard(
                  title: 'Total Cases',
                  value: caseValue,
                  icon: Icons.folder_copy_outlined,
                  color: _accent,
                ),
                _metricCard(
                  title: 'Evidence Files',
                  value: totalValue,
                  icon: Icons.description_outlined,
                  color: Colors.orangeAccent,
                ),
                _metricCard(
                  title: 'Verified',
                  value: verifiedValue,
                  icon: Icons.verified_outlined,
                  color: Colors.greenAccent,
                ),
                _metricCard(
                  title: 'Pending',
                  value: pendingValue,
                  icon: Icons.pending_actions,
                  color: Colors.amberAccent,
                ),
                _metricCard(
                  title: 'Failed',
                  value: failedValue,
                  icon: Icons.gpp_bad_outlined,
                  color: Colors.redAccent,
                ),
              ],
            );
          },
        );
      },
    );
  }

  IconData _activityIcon(String type) {
    switch (type) {
      case 'case':
        return Icons.folder;
      case 'uploaded':
        return Icons.upload_file;
      case 'verified':
        return Icons.verified;
      case 'failed':
        return Icons.warning_amber;
      default:
        return Icons.history;
    }
  }

  Color _activityColor(String type) {
    switch (type) {
      case 'case':
        return _accent;
      case 'uploaded':
        return Colors.orangeAccent;
      case 'verified':
        return Colors.greenAccent;
      case 'failed':
        return Colors.redAccent;
      default:
        return Colors.white70;
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildRecentActivity() {
    return StreamBuilder<List<DashboardActivity>>(
      stream: _activityStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Unable to load recent activities.',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: _accent)),
          );
        }

        final activities = snapshot.data ?? [];

        if (activities.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: Column(
                children: [
                  Icon(Icons.history, color: _accent, size: 42),
                  SizedBox(height: 12),
                  Text(
                    'No Recent Activity',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'This investigator has no recorded recent activity.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            ),
          );
        }

        return Card(
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activities.length,
            separatorBuilder: (_, _) =>
                const Divider(color: _border, height: 1),
            itemBuilder: (context, index) {
              final activity = activities[index];
              final color = _activityColor(activity.type);

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.13),
                  child: Icon(_activityIcon(activity.type), color: color),
                ),
                title: Text(
                  activity.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${activity.description}\n${_formatDate(activity.date)}',
                  style: const TextStyle(color: Colors.white60, height: 1.5),
                ),
                isThreeLine: true,
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildDashboard() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'INVESTIGATOR DASHBOARD',
              style: TextStyle(
                color: _accent,
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.investigatorEmail,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Investigator ID: ${widget.investigatorId}',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 26),
            const Text(
              'Overview',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            _buildOverview(),
            const SizedBox(height: 26),
            const Text(
              'Recent Activity',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildRecentActivity(),
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.visibility_outlined, color: _accent),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Read-only view. Private evidence files '
                        'cannot be opened or downloaded from this dashboard.',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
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
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _background,
            body: Center(child: CircularProgressIndicator(color: _accent)),
          );
        }

        if (snapshot.hasError || snapshot.data != 'admin') {
          return Scaffold(
            backgroundColor: _background,
            appBar: AppBar(
              backgroundColor: _header,
              title: const Text('Access Denied'),
            ),
            body: const Center(
              child: Text(
                'Administrator access is required.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        _initializeStreams();

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            backgroundColor: _header,
            title: const Text('Investigator Dashboard'),
          ),
          body: _buildDashboard(),
        );
      },
    );
  }
}
