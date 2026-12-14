import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class EvidenceQrScreen extends StatefulWidget {
  final String userId;
  final String caseId;
  final String evidenceId;

  const EvidenceQrScreen({
    super.key,
    required this.userId,
    required this.caseId,
    required this.evidenceId,
  });

  @override
  State<EvidenceQrScreen> createState() => _EvidenceQrScreenState();
}

class _EvidenceQrScreenState extends State<EvidenceQrScreen> {
  static const Color background = Color(0xFF0B1220);
  static const Color cardColor = Color(0xFF14213A);
  static const Color fieldColor = Color(0xFF101D32);
  static const Color accent = Color(0xFF20D6E5);
  static const Color borderColor = Color(0xFF34445F);

  String? _qrData;
  String? _error;

  DocumentReference<Map<String, dynamic>>? _tokenReference;

  DateTime? _expiresAt;
  bool _isRevoking = false;
  bool _isRevoked = false;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _createSecureQr();
  }

  Future<void> _createSecureQr() async {
    if (_isGenerating) return;

    setState(() {
      _isGenerating = true;
      _error = null;
    });

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null || currentUser.uid != widget.userId) {
        throw Exception('Only the evidence owner can generate this QR.');
      }

      final tokenReference = FirebaseFirestore.instance
          .collection('evidence_qr_registry')
          .doc();

      final expiry = DateTime.now().add(const Duration(days: 7));

      await tokenReference.set({
        'ownerUid': widget.userId,
        'caseId': widget.caseId,
        'evidenceId': widget.evidenceId,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiry),
        'revoked': false,
      });

      if (!mounted) return;

      setState(() {
        _tokenReference = tokenReference;
        _expiresAt = expiry;
        _qrData = 'tracechain://passport/${tokenReference.id}';
        _isRevoked = false;
        _isGenerating = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isGenerating = false;
      });
    }
  }

  Future<void> _revokeQr() async {
    if (_tokenReference == null || _isRevoking || _isRevoked) {
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.redAccent,
          size: 35,
        ),
        title: const Text(
          'Revoke QR Code?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This QR code will stop working permanently. '
          'You will need to generate a new QR code.',
          style: TextStyle(color: Colors.white70, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Revoke QR',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isRevoking = true);

    try {
      await _tokenReference!.update({'revoked': true});

      if (!mounted) return;

      setState(() {
        _isRevoked = true;
        _isRevoking = false;
      });

      _showMessage('QR code revoked successfully.');
    } catch (e) {
      if (!mounted) return;

      setState(() => _isRevoking = false);
      _showMessage('Could not revoke QR: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: cardColor,
        ),
      );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not available';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: fieldColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 21),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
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

  Widget _buildStatus() {
    final active = !_isRevoked;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      decoration: BoxDecoration(
        color: active
            ? Colors.greenAccent.withValues(alpha: 0.10)
            : Colors.redAccent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: active ? Colors.greenAccent : Colors.redAccent,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: active ? Colors.greenAccent : Colors.redAccent,
          ),
          const SizedBox(width: 8),
          Text(
            active ? 'QR ACTIVE' : 'QR REVOKED',
            style: TextStyle(
              color: active ? Colors.greenAccent : Colors.redAccent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrPreview() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          const Text(
            'SCAN EVIDENCE PASSPORT',
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 19),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Opacity(
              opacity: _isRevoked ? 0.35 : 1,
              child: QrImageView(
                data: _qrData!,
                version: QrVersions.auto,
                size: 230,
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
              ),
            ),
          ),
          const SizedBox(height: 19),
          _buildStatus(),
          const SizedBox(height: 12),
          const Text(
            'Scan this QR code using the TraceChain scanner.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          const Icon(Icons.qr_code_2, color: Colors.redAccent, size: 48),
          const SizedBox(height: 15),
          const Text(
            'QR Generation Failed',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            _error ?? 'An unexpected error occurred.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _isGenerating ? null : _createSecureQr,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: background,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityNote() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: accent, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Secure QR Protection',
                  style: TextStyle(
                    color: accent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'This QR contains an opaque random token only. '
                  'It does not expose User ID, Case ID, Evidence ID, '
                  'private file URLs or storage paths.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Evidence QR Code',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'SMART EVIDENCE PASSPORT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: accent,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'A secure, time-limited identity for your evidence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 25),

                  if (_isGenerating && _qrData == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 55),
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: accent),
                          SizedBox(height: 16),
                          Text(
                            'Generating secure QR code...',
                            style: TextStyle(color: Colors.white60),
                          ),
                        ],
                      ),
                    )
                  else if (_error != null)
                    _buildErrorState()
                  else if (_qrData != null)
                    _buildQrPreview(),

                  if (_qrData != null) ...[
                    const SizedBox(height: 22),

                    _buildInfoCard(
                      icon: Icons.fingerprint,
                      label: 'EVIDENCE ID',
                      value: widget.evidenceId,
                    ),

                    const SizedBox(height: 12),

                    _buildInfoCard(
                      icon: Icons.event_available_outlined,
                      label: 'QR EXPIRY',
                      value: _formatDate(_expiresAt),
                    ),

                    const SizedBox(height: 12),

                    _buildInfoCard(
                      icon: Icons.timer_outlined,
                      label: 'VALIDITY',
                      value: '7 days from generation',
                    ),

                    const SizedBox(height: 22),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isRevoked || _isRevoking ? null : _revokeQr,
                        icon: _isRevoking
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _isRevoked
                                    ? Icons.block
                                    : Icons.remove_circle_outline,
                              ),
                        label: Text(
                          _isRevoking
                              ? 'Revoking...'
                              : _isRevoked
                              ? 'QR Revoked'
                              : 'Revoke QR Code',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.redAccent.withValues(
                            alpha: 0.3,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                    _buildSecurityNote(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
