import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'investigator_dashboard_screen.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();

  late final Future<String> _roleFuture;
  String _searchQuery = '';

  static const Color _background = Color(0xFF0B1220);
  static const Color _header = Color(0xFF14213A);
  static const Color _card = Color(0xFF172840);
  static const Color _accent = Color(0xFF20D6E5);
  static const Color _border = Color(0xFF34445F);

  @override
  void initState() {
    super.initState();
    _roleFuture = _authService.getAppRole();
  }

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
          return _buildMessageScreen(
            'Unable to verify administrator access.',
            Icons.lock_outline,
          );
        }

        if (roleSnapshot.data != 'admin') {
          return _buildMessageScreen(
            'Access denied. Admin only.',
            Icons.gpp_bad_outlined,
          );
        }

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            title: const Text(
              'User Management',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: _header,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestore.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildMessage(
                  'Unable to load users.\n${snapshot.error}',
                  Icons.cloud_off_outlined,
                  color: Colors.redAccent,
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: _accent),
                );
              }

              final documents = snapshot.data?.docs ?? [];

              final adminCount = documents.where((doc) {
                return doc.data()['appRole']?.toString() == 'admin';
              }).length;

              final investigatorCount = documents.where((doc) {
                final role =
                    doc.data()['appRole']?.toString() ?? 'investigator';
                return role == 'investigator';
              }).length;

              final filteredDocuments = documents.where((doc) {
                final email =
                    doc.data()['email']?.toString().toLowerCase() ?? '';
                return email.contains(_searchQuery);
              }).toList();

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
                    const Text(
                      'User Overview',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 13),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 650 ? 3 : 2;

                        return GridView.count(
                          crossAxisCount: columns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: columns == 3 ? 1.65 : 1.4,
                          children: [
                            _buildCountCard(
                              'Total Users',
                              documents.length,
                              Icons.people_alt_outlined,
                              _accent,
                            ),
                            _buildCountCard(
                              'Administrators',
                              adminCount,
                              Icons.admin_panel_settings_outlined,
                              Colors.blueAccent,
                            ),
                            _buildCountCard(
                              'Investigators',
                              investigatorCount,
                              Icons.person_search_outlined,
                              Colors.greenAccent,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.security, color: _accent, size: 24),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Secure Role Management',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Role changes are handled through the trusted Admin SDK tool to synchronize Firebase claims and Firestore safely.',
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Registered Users',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${filteredDocuments.length} users',
                          style: const TextStyle(
                            color: _accent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value.trim().toLowerCase();
                        });
                      },
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search users by email...',
                        hintStyle: const TextStyle(color: Colors.white38),
                        prefixIcon: const Icon(Icons.search, color: _accent),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white60,
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: _card,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 15,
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
                    const SizedBox(height: 15),
                    if (documents.isEmpty)
                      _buildMessage(
                        'No users have registered yet.',
                        Icons.people_outline,
                      )
                    else if (filteredDocuments.isEmpty)
                      _buildMessage(
                        'No users match your search.',
                        Icons.search_off,
                      )
                    else
                      ...filteredDocuments.map((document) {
                        return _buildUserCard(document, document.data());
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
          Icon(Icons.manage_accounts_outlined, color: _accent, size: 43),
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
                  'User Management',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Monitor registered platform accounts',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountCard(String title, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
    Map<String, dynamic> data,
  ) {
    final uid = document.id;
    final email = data['email']?.toString() ?? 'No email';
    final role = data['appRole']?.toString() ?? 'investigator';
    final isAdmin = role == 'admin';
    final isCurrentUser = uid == FirebaseAuth.instance.currentUser?.uid;

    final roleColor = isAdmin ? _accent : Colors.greenAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              CircleAvatar(
                radius: 23,
                backgroundColor: roleColor.withValues(alpha: 0.15),
                child: Icon(
                  isAdmin ? Icons.admin_panel_settings : Icons.person_outline,
                  color: roleColor,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  email,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              if (isCurrentUser)
                const Icon(
                  Icons.verified_user_outlined,
                  color: _accent,
                  size: 20,
                ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Text(
                'Account Role',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: roleColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: roleColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  role.toUpperCase(),
                  style: TextStyle(
                    color: roleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          if (isCurrentUser) ...[
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.info_outline, color: _accent, size: 15),
                SizedBox(width: 6),
                Text(
                  'Currently signed-in account',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFF101D30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, color: Colors.white54, size: 15),
                SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'Role managed securely by Admin SDK',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          // Show the dashboard button only for Investigator accounts.
          if (!isAdmin) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvestigatorDashboardScreen(
                        investigatorId: uid,
                        investigatorEmail: email,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.dashboard_outlined),
                label: const Text('View Dashboard'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: _background,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessageScreen(String message, IconData icon) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('User Management'),
        backgroundColor: _header,
        foregroundColor: Colors.white,
      ),
      body: _buildMessage(message, icon),
    );
  }

  Widget _buildMessage(
    String message,
    IconData icon, {
    Color color = Colors.white70,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 42),
            const SizedBox(height: 13),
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
