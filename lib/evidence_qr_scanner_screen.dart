import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'evidence_passport_screen.dart';

class EvidenceQrScannerScreen extends StatefulWidget {
  const EvidenceQrScannerScreen({super.key});

  @override
  State<EvidenceQrScannerScreen> createState() =>
      _EvidenceQrScannerScreenState();
}

class _EvidenceQrScannerScreenState extends State<EvidenceQrScannerScreen> {
  bool _processing = false;

  static const Color _background = Color(0xFF0B1220);
  static const Color _surface = Color(0xFF14213A);
  static const Color _accent = Color(0xFF20D6E5);

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (_processing) return;

    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;

      if (value == null || value.trim().isEmpty) continue;

      final uri = Uri.tryParse(value.trim());

      if (uri == null ||
          uri.scheme != 'tracechain' ||
          uri.host != 'passport' ||
          uri.pathSegments.length != 1 ||
          uri.pathSegments.first.isEmpty ||
          uri.hasQuery ||
          uri.hasFragment ||
          uri.hasPort ||
          uri.userInfo.isNotEmpty) {
        _showError('Invalid TraceChain QR code.');
        return;
      }

      if (!mounted) return;

      setState(() => _processing = true);

      try {
        final currentUser = FirebaseAuth.instance.currentUser;

        if (currentUser == null) {
          throw Exception('Please login first.');
        }

        final token = uri.pathSegments.first;

        final tokenSnapshot = await FirebaseFirestore.instance
            .collection('evidence_qr_registry')
            .doc(token)
            .get();

        if (!tokenSnapshot.exists) {
          throw Exception('QR token not found.');
        }

        final data = tokenSnapshot.data();

        if (data == null ||
            data['ownerUid'] is! String ||
            data['caseId'] is! String ||
            data['evidenceId'] is! String ||
            data['revoked'] is! bool ||
            data['expiresAt'] is! Timestamp) {
          throw Exception('Invalid QR registry record.');
        }

        if (data['revoked'] == true) {
          _showError('This QR code has been revoked.');
          return;
        }

        final expiry = (data['expiresAt'] as Timestamp).toDate();

        if (!expiry.isAfter(DateTime.now())) {
          _showError('This QR code has expired. Generate a new QR.');
          return;
        }

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => EvidencePassportScreen(
              userId: data['ownerUid'] as String,
              caseId: data['caseId'] as String,
              evidenceId: data['evidenceId'] as String,
            ),
          ),
        );
      } catch (_) {
        if (!mounted) return;

        _showError(
          'QR access denied or invalid. '
          'Only authorized users can open this passport.',
        );
      }

      return;
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    setState(() => _processing = true);

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFB93838),
          duration: const Duration(seconds: 2),
        ),
      );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _processing = false);
      }
    });
  }

  Widget _buildScannerFrame() {
    return Container(
      width: 270,
      height: 270,
      decoration: BoxDecoration(
        border: Border.all(color: _accent, width: 3),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.18),
            blurRadius: 22,
            spreadRadius: 3,
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          Icons.qr_code_scanner_rounded,
          color: Colors.white70,
          size: 48,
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
          'Scan Evidence QR',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        backgroundColor: _surface,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 22),
            const Icon(Icons.verified_user_outlined, color: _accent, size: 32),
            const SizedBox(height: 10),
            const Text(
              'Evidence Passport Scanner',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 25),
              child: Text(
                'Scan a valid TraceChain QR code to access '
                'the registered evidence passport.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF9EADC2),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: MobileScanner(onDetect: _handleDetection),
                      ),
                      _buildScannerFrame(),
                      if (_processing)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.72),
                            child: const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(color: _accent),
                                  SizedBox(height: 16),
                                  Text(
                                    'Validating QR code...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF34445F)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.center_focus_strong_rounded,
                    color: _accent,
                    size: 25,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Place the complete QR code inside the scanning frame. '
                      'Keep your camera steady.',
                      style: TextStyle(
                        color: Color(0xFFD1DAE8),
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
