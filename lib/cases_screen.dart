import 'package:flutter/material.dart';

import 'case_model.dart';
import 'case_service.dart';
import 'case_report_service.dart';

class CasesScreen extends StatefulWidget {
  const CasesScreen({super.key});

  @override
  State<CasesScreen> createState() => _CasesScreenState();
}

class _CasesScreenState extends State<CasesScreen> {
  final CaseReportService _reportService = CaseReportService();
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _generatingReports = {};

  late final Stream<List<CaseModel>> _casesStream;

  String _searchQuery = '';
  String _selectedStatus = 'All';

  static const Color _background = Color(0xFF0B1220);
  static const Color _surface = Color(0xFF16243B);
  static const Color _accent = Color(0xFF20D6E5);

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

  Future<void> _generateReport(CaseModel caseItem) async {
    if (_generatingReports.contains(caseItem.id)) return;

    setState(() => _generatingReports.add(caseItem.id));

    try {
      await _reportService.generateAndShare(caseItem);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF report generated successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report generation failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _generatingReports.remove(caseItem.id));
      }
    }
  }

  List<CaseModel> _filterCases(List<CaseModel> cases) {
    final query = _searchQuery.trim().toLowerCase();

    return cases.where((caseItem) {
      final matchesSearch =
          query.isEmpty ||
          caseItem.title.toLowerCase().contains(query) ||
          caseItem.caseNumber.toLowerCase().contains(query) ||
          caseItem.description.toLowerCase().contains(query);

      final matchesStatus =
          _selectedStatus == 'All' ||
          caseItem.status.toLowerCase() == _selectedStatus.toLowerCase();

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Color _statusColor(String status) {
    final value = status.toLowerCase();

    if (value.contains('complete') || value.contains('closed')) {
      return Colors.greenAccent;
    }
    if (value.contains('pending') || value.contains('progress')) {
      return Colors.orangeAccent;
    }
    if (value.contains('failed') || value.contains('reject')) {
      return Colors.redAccent;
    }
    return _accent;
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(List<CaseModel> cases) {
    final activeCount = cases.where((item) {
      final status = item.status.toLowerCase();
      return !status.contains('complete') && !status.contains('closed');
    }).length;

    final completedCount = cases.length - activeCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        children: [
          _buildSummaryCard(
            title: 'Total Cases',
            value: '${cases.length}',
            icon: Icons.folder_copy_outlined,
            color: _accent,
          ),
          const SizedBox(width: 10),
          _buildSummaryCard(
            title: 'Active',
            value: '$activeCount',
            icon: Icons.pending_actions_outlined,
            color: Colors.orangeAccent,
          ),
          const SizedBox(width: 10),
          _buildSummaryCard(
            title: 'Completed',
            value: '$completedCount',
            icon: Icons.check_circle_outline,
            color: Colors.greenAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter(List<CaseModel> cases) {
    final statuses =
        cases
            .map((item) => item.status)
            .where((status) => status.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    final availableStatuses = ['All', ...statuses];
    final selectedStatus = availableStatuses.contains(_selectedStatus)
        ? _selectedStatus
        : 'All';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Find Your Case',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) {
              setState(() => _searchQuery = value);
            },
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search title, case number or description...',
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
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: selectedStatus,
            dropdownColor: _surface,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.filter_list, color: _accent),
              labelText: 'Filter by status',
              labelStyle: const TextStyle(color: Colors.white60),
              filled: true,
              fillColor: _surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
            items: [
              const DropdownMenuItem(value: 'All', child: Text('All Statuses')),
              ...statuses.map(
                (status) =>
                    DropdownMenuItem(value: status, child: Text(status)),
              ),
            ],
            onChanged: (value) {
              setState(() => _selectedStatus = value ?? 'All');
            },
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
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.white38, size: 15),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildCaseCard(CaseModel caseItem) {
    final isGenerating = _generatingReports.contains(caseItem.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.folder_copy_outlined,
                  color: _accent,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      caseItem.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      caseItem.caseNumber,
                      style: const TextStyle(
                        color: _accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(caseItem.status),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            caseItem.description.isEmpty
                ? 'No description available.'
                : caseItem.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.calendar_today_outlined,
            'Created: ${caseItem.createdAt.day}/${caseItem.createdAt.month}/${caseItem.createdAt.year}',
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isGenerating ? null : () => _generateReport(caseItem),
              icon: isGenerating
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _background,
                      ),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(
                isGenerating ? 'Generating Report...' : 'Generate PDF Report',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                disabledBackgroundColor: _accent.withValues(alpha: 0.45),
                foregroundColor: _background,
                disabledForegroundColor: _background,
                padding: const EdgeInsets.symmetric(vertical: 13),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _accent.withValues(alpha: 0.7), size: 58),
            const SizedBox(height: 16),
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
              subtitle,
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
          'My Cases',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF111D32),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<List<CaseModel>>(
        stream: _casesStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }

          if (snapshot.hasError) {
            return _buildEmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Unable to Load Cases',
              subtitle:
                  'Please check your connection and try again.\n${snapshot.error}',
            );
          }

          final cases = snapshot.data ?? [];

          if (cases.isEmpty) {
            return _buildEmptyState(
              icon: Icons.folder_open_outlined,
              title: 'No Cases Found',
              subtitle: 'Your cases will appear here after you create one.',
            );
          }

          final filteredCases = _filterCases(cases);

          return Column(
            children: [
              _buildSummary(cases),
              _buildSearchAndFilter(cases),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                child: Row(
                  children: [
                    const Icon(Icons.list_alt, color: _accent, size: 17),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Showing ${filteredCases.length} of ${cases.length} cases',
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
                child: filteredCases.isEmpty
                    ? _buildEmptyState(
                        icon: Icons.search_off,
                        title: 'No Matching Cases',
                        subtitle:
                            'Try another search term or change the status filter.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                        itemCount: filteredCases.length,
                        itemBuilder: (context, index) {
                          return _buildCaseCard(filteredCases[index]);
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
