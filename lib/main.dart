import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'supabase_service.dart';
import 'auth_service.dart';

import 'login_screen.dart';
import 'cases_screen.dart';
import 'evidence_screen.dart';
import 'create_case_screen.dart';
import 'upload_evidence_screen.dart';
import 'admin_users_screen.dart';
import 'admin_all_cases_screen.dart';
import 'admin_all_evidence_screen.dart';
import 'admin_analytics_screen.dart';
import 'admin_audit_screen.dart';

import 'dashboard_stats_service.dart';
import 'dashboard_activity_service.dart';

const Color appBackground = Color(0xFF0B1220);
const Color appHeader = Color(0xFF14213A);
const Color appCard = Color(0xFF172840);
const Color appAccent = Color(0xFF20D6E5);
const Color appBorder = Color(0xFF34445F);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TraceChainApp());
}

class TraceChainApp extends StatefulWidget {
  const TraceChainApp({super.key});

  @override
  State<TraceChainApp> createState() => _TraceChainAppState();
}

class _TraceChainAppState extends State<TraceChainApp> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _initialize();
  }

  Future<void> _initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await SupabaseService.initialize();
  }

  void _retry() {
    setState(() {
      _initialization = _initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TraceChain',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: appBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: appAccent,
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: appHeader,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: appCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: appBorder),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: appCard,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingScreen(message: 'Initializing TraceChain...');
          }

          if (snapshot.hasError) {
            return _InitializationError(
              error: snapshot.error.toString(),
              onRetry: _retry,
            );
          }

          return const AuthGate();
        },
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  final String message;

  const _LoadingScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shield_outlined, color: appAccent, size: 65),
            const SizedBox(height: 20),
            const CircularProgressIndicator(color: appAccent),
            const SizedBox(height: 18),
            Text(message, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

class _InitializationError extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _InitializationError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.redAccent,
                size: 55,
              ),
              const SizedBox(height: 16),
              const Text(
                'Initialization Failed',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// AUTH GATE

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen(message: 'Checking authentication...');
        }

        if (snapshot.hasError) {
          return _InitializationError(
            error: snapshot.error.toString(),
            onRetry: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const AuthGate()),
              );
            },
          );
        }

        if (snapshot.data == null) {
          return const LoginScreen();
        }

        return const DashboardScreen();
      },
    );
  }
}

// MAIN DASHBOARD

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  late Future<String> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = AuthService().getAppRole();
  }

  void _refreshRole() {
    setState(() {
      _roleFuture = AuthService().getAppRole();
    });
  }

  void _openAdminUsers() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminUsersScreen()),
    ).then((_) => _refreshRole());
  }

  void _openAdminAllCases() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminAllCasesScreen()),
    );
  }

  void _openAdminAllEvidence() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminAllEvidenceScreen()),
    );
  }

  void _openAdminAnalytics() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminAnalyticsScreen()),
    );
  }

  void _openAdminAudit() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminAuditScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen(message: 'Loading your dashboard...');
        }

        if (snapshot.hasError) {
          return _InitializationError(
            error: snapshot.error.toString(),
            onRetry: _refreshRole,
          );
        }

        final isAdmin = snapshot.data == 'admin';

        final pages = <Widget>[
          HomeTab(
            isAdmin: isAdmin,
            onOpenCases: () => setState(() => _selectedIndex = 1),
            onOpenEvidence: () => setState(() => _selectedIndex = 2),
            onOpenAdmin: _openAdminUsers,
            onOpenAllCases: _openAdminAllCases,
            onOpenAllEvidence: _openAdminAllEvidence,
            onOpenAnalytics: _openAdminAnalytics,
            onOpenAudit: _openAdminAudit,
          ),
          const CasesScreen(),
          const EvidenceScreen(),
          ProfileTab(isAdmin: isAdmin, onOpenAdmin: _openAdminUsers),
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 12,
            title: Row(
              children: [
                const Icon(Icons.shield_outlined, color: appAccent, size: 28),
                const SizedBox(width: 9),
                const Flexible(
                  child: Text(
                    'TraceChain',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              if (isAdmin)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: appCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: appBorder),
                      ),
                      child: const Text(
                        'ADMIN',
                        style: TextStyle(
                          color: appAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No new notifications.')),
                  );
                },
                icon: const Icon(Icons.notifications_none),
              ),
              IconButton(
                tooltip: 'Logout',
                onPressed: () async {
                  await AuthService().logout();
                },
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: IndexedStack(index: _selectedIndex, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            backgroundColor: appHeader,
            indicatorColor: appAccent.withValues(alpha: 0.18),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home, color: appAccent),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.folder_outlined),
                selectedIcon: Icon(Icons.folder, color: appAccent),
                label: 'Cases',
              ),
              NavigationDestination(
                icon: Icon(Icons.description_outlined),
                selectedIcon: Icon(Icons.description, color: appAccent),
                label: 'Evidence',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person, color: appAccent),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

// HOME TAB

class HomeTab extends StatefulWidget {
  final bool isAdmin;
  final VoidCallback onOpenCases;
  final VoidCallback onOpenEvidence;
  final VoidCallback onOpenAdmin;
  final VoidCallback onOpenAllCases;
  final VoidCallback onOpenAllEvidence;
  final VoidCallback onOpenAnalytics;
  final VoidCallback onOpenAudit;

  const HomeTab({
    super.key,
    required this.isAdmin,
    required this.onOpenCases,
    required this.onOpenEvidence,
    required this.onOpenAdmin,
    required this.onOpenAllCases,
    required this.onOpenAllEvidence,
    required this.onOpenAnalytics,
    required this.onOpenAudit,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final DashboardStatsService _statsService;
  late final DashboardActivityService _activityService;

  late final Stream<int> _casesStream;
  late final Stream<VerificationCounts> _countsStream;
  late final Stream<List<DashboardActivity>> _activityStream;

  @override
  void initState() {
    super.initState();

    _statsService = DashboardStatsService();
    _activityService = DashboardActivityService();

    _casesStream = _statsService.getTotalCasesCount();
    _countsStream = _statsService.getVerificationCounts();
    _activityStream = _activityService.getRecentActivities(limit: 10);
  }

  void _openScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
        decoration: BoxDecoration(
          color: appCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: appBorder),
        ),
        child: Column(
          children: [
            Icon(icon, color: appAccent, size: 28),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activityIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'case':
        icon = Icons.folder;
        color = appAccent;
        break;
      case 'uploaded':
        icon = Icons.upload_file;
        color = Colors.orangeAccent;
        break;
      case 'verified':
        icon = Icons.verified;
        color = Colors.greenAccent;
        break;
      case 'failed':
        icon = Icons.warning_amber;
        color = Colors.redAccent;
        break;
      default:
        icon = Icons.history;
        color = Colors.white70;
    }

    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.13),
      child: Icon(icon, color: color),
    );
  }

  String _formatActivityDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildStatGrid({
    required String caseValue,
    required String totalValue,
    required String verifiedValue,
    required String pendingValue,
    required String failedValue,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 3 : 2;
        const spacing = 12.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          alignment: WrapAlignment.center,
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'Total Cases',
                value: caseValue,
                icon: Icons.folder_copy_outlined,
                color: appAccent,
                onTap: widget.onOpenCases,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'Evidence Files',
                value: totalValue,
                icon: Icons.description_outlined,
                color: Colors.orangeAccent,
                onTap: widget.onOpenEvidence,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'Verified',
                value: verifiedValue,
                icon: Icons.verified_outlined,
                color: Colors.greenAccent,
                onTap: widget.onOpenEvidence,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'Pending',
                value: pendingValue,
                icon: Icons.pending_actions,
                color: Colors.amberAccent,
                onTap: widget.onOpenEvidence,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'Failed',
                value: failedValue,
                icon: Icons.gpp_bad_outlined,
                color: Colors.redAccent,
                onTap: widget.onOpenEvidence,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 3 : 2;
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: itemWidth,
              child: _quickAction(
                icon: Icons.create_new_folder_outlined,
                title: 'Create New Case',
                onTap: () => _openScreen(const CreateCaseScreen()),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _quickAction(
                icon: Icons.cloud_upload_outlined,
                title: 'Upload Evidence',
                onTap: () => _openScreen(const UploadEvidenceScreen()),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _quickAction(
                icon: Icons.verified_user_outlined,
                title: 'Verify Evidence',
                onTap: widget.onOpenEvidence,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdminActions() {
    final actions = [
      (
        icon: Icons.admin_panel_settings,
        title: 'Admin User Management',
        onTap: widget.onOpenAdmin,
      ),
      (
        icon: Icons.folder_copy_outlined,
        title: 'View All Cases',
        onTap: widget.onOpenAllCases,
      ),
      (
        icon: Icons.policy_outlined,
        title: 'View All Evidence',
        onTap: widget.onOpenAllEvidence,
      ),
      (
        icon: Icons.analytics_outlined,
        title: 'Admin Analytics Dashboard',
        onTap: widget.onOpenAnalytics,
      ),
      (
        icon: Icons.fact_check_outlined,
        title: 'Admin Audit Monitoring',
        onTap: widget.onOpenAudit,
      ),
    ];

    return Column(
      children: [
        for (final action in actions) ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: action.onTap,
              icon: Icon(action.icon),
              label: Text(action.title),
              style: OutlinedButton.styleFrom(
                foregroundColor: appAccent,
                side: const BorderSide(color: appAccent),
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildRecentActivity() {
    return StreamBuilder<List<DashboardActivity>>(
      stream: _activityStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Unable to load activity: ${snapshot.error}',
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: appAccent)),
          );
        }

        final activities = snapshot.data ?? [];

        if (activities.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: Column(
                children: [
                  Icon(Icons.history, color: appAccent, size: 42),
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
                    'Your recent case and evidence activities will appear here.',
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
                const Divider(color: appBorder, height: 1),
            itemBuilder: (context, index) {
              final activity = activities[index];

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                leading: _activityIcon(activity.type),
                title: Text(
                  activity.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${activity.description}\n'
                  '${_formatActivityDate(activity.date)}',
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'WELCOME BACK,',
              style: TextStyle(
                color: appAccent,
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              widget.isAdmin ? 'Administrator' : 'Investigator',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Manage and protect your digital evidence.',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 14,
                height: 1.4,
              ),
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
            StreamBuilder<int>(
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
                        : counts != null
                        ? '${counts.total}'
                        : '...';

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

                    return _buildStatGrid(
                      caseValue: caseValue,
                      totalValue: totalValue,
                      verifiedValue: verifiedValue,
                      pendingValue: pendingValue,
                      failedValue: failedValue,
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 26),
            const Text(
              'Quick Actions',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            _buildQuickActions(),
            if (widget.isAdmin) ...[
              const SizedBox(height: 24),
              const Text(
                'Administration',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildAdminActions(),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent Activity',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenEvidence,
                  child: const Text(
                    'View Evidence',
                    style: TextStyle(color: appAccent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildRecentActivity(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// PROFILE TAB

class ProfileTab extends StatelessWidget {
  final bool isAdmin;
  final VoidCallback onOpenAdmin;

  const ProfileTab({
    super.key,
    required this.isAdmin,
    required this.onOpenAdmin,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: appCard,
          title: const Text('Logout'),
          content: const Text(
            'Are you sure you want to logout from TraceChain?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await AuthService().logout();
    }
  }

  Widget _profileInfo({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: appAccent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: appAccent),
        ),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? 'Not available';
    final role = isAdmin ? 'Administrator' : 'Investigator';
    final displayName = email == 'Not available'
        ? 'TraceChain User'
        : email.split('@').first;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 35),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [appHeader, appCard, appAccent.withValues(alpha: 0.12)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: appBorder),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: appAccent, width: 2),
                  ),
                  child: const CircleAvatar(
                    radius: 43,
                    backgroundColor: appCard,
                    child: Icon(
                      Icons.person_outline,
                      size: 45,
                      color: appAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: appAccent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: appAccent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: appAccent,
                        size: 16,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        role,
                        style: const TextStyle(
                          color: appAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'ACCOUNT INFORMATION',
            style: TextStyle(
              color: appAccent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          _profileInfo(
            icon: Icons.email_outlined,
            title: 'Email Address',
            value: email,
          ),
          _profileInfo(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Account Role',
            value: role,
          ),
          _profileInfo(
            icon: Icons.fingerprint,
            title: 'User ID',
            value: user?.uid ?? 'Not available',
          ),
          if (isAdmin) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onOpenAdmin,
              icon: const Icon(Icons.manage_accounts),
              label: const Text('Manage Users'),
              style: OutlinedButton.styleFrom(
                foregroundColor: appAccent,
                side: const BorderSide(color: appAccent),
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ],
          const SizedBox(height: 26),
          const Divider(color: appBorder),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Logout from TraceChain'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'TraceChain • Digital Evidence Management',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
