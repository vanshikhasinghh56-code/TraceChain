import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'case_model.dart';

class CaseReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> generateAndShare(CaseModel caseItem) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    if (caseItem.investigatorId != user.uid) {
      throw Exception('You are not authorized to access this case.');
    }

    // Fetch evidence records for this case.
    final evidenceSnapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('cases')
        .doc(caseItem.id)
        .collection('evidence')
        .orderBy('uploadedAt', descending: true)
        .get();

    // Fetch custody history for every evidence record.
    final evidenceReports = await Future.wait(
      evidenceSnapshot.docs.map((evidenceDoc) async {
        final eventsSnapshot = await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cases')
            .doc(caseItem.id)
            .collection('evidence')
            .doc(evidenceDoc.id)
            .collection('custody_events')
            .orderBy('performedAt', descending: true)
            .get();

        return _EvidenceReport(
          id: evidenceDoc.id,
          data: evidenceDoc.data(),
          events: eventsSnapshot.docs
              .map((event) => event.data())
              .toList(),
        );
      }),
    );

    final generatedAt = DateTime.now();
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'TRACECHAIN | DIGITAL EVIDENCE REPORT',
            style: pw.TextStyle(
              fontSize: 9,
              color: PdfColors.blueGrey700,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey,
            ),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 20),

          pw.Center(
            child: pw.Text(
              'TRACECHAIN',
              style: pw.TextStyle(
                fontSize: 25,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
          ),

          pw.SizedBox(height: 5),

          pw.Center(
            child: pw.Text(
              'DIGITAL EVIDENCE CASE REPORT',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),

          pw.SizedBox(height: 8),

          pw.Center(
            child: pw.Text(
              'Generated: ${_formatDate(generatedAt)}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),

          pw.SizedBox(height: 25),

          _sectionTitle('1. CASE INFORMATION'),

          _infoRow('Case Number', caseItem.caseNumber),
          _infoRow('Case Title', caseItem.title),
          _infoRow('Description', caseItem.description),
          _infoRow('Status', caseItem.status),
          _infoRow('Investigator ID', caseItem.investigatorId),
          _infoRow('Created At', _formatDate(caseItem.createdAt)),

          pw.SizedBox(height: 20),

          _sectionTitle('2. EVIDENCE SUMMARY'),

          _infoRow(
            'Total Evidence Files',
            evidenceReports.length.toString(),
          ),

          _infoRow(
            'Verified',
            evidenceReports
                .where((e) => e.verificationStatus == 'VERIFIED')
                .length
                .toString(),
          ),

          _infoRow(
            'Failed',
            evidenceReports
                .where((e) => e.verificationStatus == 'FAILED')
                .length
                .toString(),
          ),

          _infoRow(
            'Pending',
            evidenceReports
                .where((e) => e.verificationStatus == 'PENDING')
                .length
                .toString(),
          ),

          pw.SizedBox(height: 18),

          if (evidenceReports.isEmpty)
            pw.Text('No evidence files found for this case.')
          else
            ...evidenceReports.asMap().entries.map((entry) {
              final index = entry.key;
              final evidence = entry.value;

              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(height: 12),

                  _sectionTitle(
                    'Evidence ${index + 1}: ${_value(evidence.data['fileName'])}',
                  ),

                  _infoRow('Evidence ID', evidence.id),
                  _infoRow(
                    'File Type',
                    _value(evidence.data['fileType']),
                  ),
                  _infoRow(
                    'Uploaded By',
                    _value(evidence.data['uploadedBy']),
                  ),
                  _infoRow(
                    'Uploaded At',
                    _formatDate(_date(evidence.data['uploadedAt'])),
                  ),
                  _infoRow(
                    'SHA-256 Hash',
                    _value(evidence.data['sha256Hash']),
                  ),
                  _infoRow(
                    'Verification Status',
                    evidence.verificationStatus,
                  ),

                  if (evidence.latestVerification != null) ...[
                    _infoRow(
                      'Latest Verification Date',
                      _formatDate(
                        _date(
                          evidence.latestVerification!['performedAt'],
                        ),
                      ),
                    ),
                    _infoRow(
                      'Verification Hash',
                      _value(
                        evidence.latestVerification!['sha256Hash'],
                      ),
                    ),
                  ],

                  pw.SizedBox(height: 10),

                  pw.Text(
                    'Chain of Custody History',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),

                  pw.SizedBox(height: 6),

                  if (evidence.events.isEmpty)
                    pw.Text(
                      'No custody events recorded.',
                      style: const pw.TextStyle(fontSize: 9),
                    )
                  else
                    ...evidence.events.asMap().entries.map((eventEntry) {
                      final event = eventEntry.value;

                      return pw.Container(
                        width: double.infinity,
                        margin: const pw.EdgeInsets.only(bottom: 7),
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            color: PdfColors.grey400,
                          ),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              '${eventEntry.key + 1}. ${_value(event['action'])}',
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              'Details: ${_value(event['details'])}',
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                            pw.Text(
                              'Performed By: ${_value(event['performedBy'])}',
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                            pw.Text(
                              'Date: ${_formatDate(_date(event['performedAt']))}',
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                            if (event['sha256Hash'] != null)
                              pw.Text(
                                'SHA-256: ${_value(event['sha256Hash'])}',
                                style: const pw.TextStyle(fontSize: 8),
                              ),
                          ],
                        ),
                      );
                    }),

                  pw.SizedBox(height: 15),
                ],
              );
            }),

          pw.SizedBox(height: 20),

          _sectionTitle('3. REPORT DISCLAIMER'),

          pw.Text(
            'This report is generated from the case, evidence metadata, '
            'and custody event records available in TraceChain at the '
            'time of generation. A matching SHA-256 hash indicates that '
            'the checked file content matches the recorded hash. It does '
            'not independently establish the origin, authenticity, or '
            'legal admissibility of the evidence.',
            style: const pw.TextStyle(fontSize: 9),
            textAlign: pw.TextAlign.justify,
          ),

          pw.SizedBox(height: 25),

          pw.Divider(),

          pw.Center(
            child: pw.Text(
              'Generated by TraceChain Digital Evidence Management System',
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColors.grey700,
              ),
            ),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();

    final safeCaseNumber = caseItem.caseNumber.replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );

    await Printing.sharePdf(
      bytes: Uint8List.fromList(bytes),
      filename: 'TraceChain_$safeCaseNumber.pdf',
    );
  }

  static pw.Widget _sectionTitle(String title) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.all(8),
      color: PdfColors.blue100,
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blue900,
        ),
      ),
    );
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 125,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }

  static String _value(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Not available';
    }
    return value.toString();
  }

  static DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static String _formatDate(DateTime? date) {
    if (date == null) return 'Not available';

    final local = date.toLocal();

    String twoDigits(int value) => value.toString().padLeft(2, '0');

    return '${twoDigits(local.day)}/${twoDigits(local.month)}/${local.year} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }
}

class _EvidenceReport {
  final String id;
  final Map<String, dynamic> data;
  final List<Map<String, dynamic>> events;

  _EvidenceReport({
    required this.id,
    required this.data,
    required this.events,
  });

  Map<String, dynamic>? get latestVerification {
    for (final event in events) {
      final action = event['action'];

      if (action == 'INTEGRITY_VERIFIED' ||
          action == 'INTEGRITY_FAILED') {
        return event;
      }
    }

    return null;
  }

  String get verificationStatus {
    final event = latestVerification;

    if (event == null) return 'PENDING';

    if (event['action'] == 'INTEGRITY_VERIFIED') {
      return 'VERIFIED';
    }

    return 'FAILED';
  }
}
