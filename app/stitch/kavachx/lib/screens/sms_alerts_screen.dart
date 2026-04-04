import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../services/database_helper.dart';
import '../services/sync_manager.dart';
import '../services/sms_scanner_service.dart';
import 'package:permission_handler/permission_handler.dart';

class SmsAlertsScreen extends StatefulWidget {
  const SmsAlertsScreen({super.key});

  @override
  State<SmsAlertsScreen> createState() => _SmsAlertsScreenState();
}

class _SmsAlertsScreenState extends State<SmsAlertsScreen> {
  late Future<List<Map<String, dynamic>>> _smsFuture;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _refreshSms();
    _autoScanOnStart();
  }

  Future<void> _autoScanOnStart() async {
    // Try to scan automatically if permission was already granted previously
    final status = await Permission.sms.status;
    if (status.isGranted) {
      _handleSync();
    }
  }

  void _refreshSms() {
    setState(() {
      _smsFuture = DatabaseHelper.instance.getAllSms();
    });
  }

  Future<void> _handleSync() async {
    setState(() => _isSyncing = true);
    await SyncManager.syncSms();
    _refreshSms();
    setState(() => _isSyncing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B101E),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _smsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting && !_isSyncing) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final messages = snapshot.data ?? [];
                  if (messages.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return _buildSmsCard(messages[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSyncing ? null : _handleSync,
        backgroundColor: const Color(0xFFFFB95F),
        foregroundColor: Colors.black,
        icon: _isSyncing 
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
            : const Icon(Symbols.sync_rounded),
        label: Text(_isSyncing ? 'SYNCING...' : 'RESCAN INBOX', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Symbols.sms_rounded, size: 64, color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          Text(
            'No SMS scanned yet.\nTap Rescan to start analysis.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: Colors.white.withOpacity(0.4)),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Requesting permissions...')),
              );
              final granted = await SmsScannerService.requestPermissions();
              if (granted) {
                _handleSync();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please allow SMS & Phone permissions in Settings.'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Grant SMS Permission'),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'KAVACHX SHIELD',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: const Color(0xFFFFB95F),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'SMS Shield',
                style: GoogleFonts.manrope(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFDAE2FD),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFB95F).withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFB95F), width: 1),
            ),
            child: const Icon(Symbols.sms_failed_rounded, color: Color(0xFFFFB95F), size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildSmsCard(Map<String, dynamic> sms) {
    final bool isPhishing = sms['isPhishing'] == 1;
    final double confidence = sms['confidenceScore'] ?? 0.0;
    
    Color statusColor = isPhishing 
        ? const Color(0xFFFF5252) 
        : const Color(0xFF4EDEA3);

    return GestureDetector(
      onTap: () => _showAnalysisSheet(sms),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF131B2E),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: statusColor.withOpacity(0.1), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPhishing ? Symbols.warning_rounded : Symbols.verified_rounded, 
                        size: 20, 
                        color: statusColor
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sms['sender'],
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Scanned at: ${sms['scannedAt'].toString().substring(11, 16)}',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Colors.white.withOpacity(0.4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                _buildSecurityBadge(isPhishing, confidence),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              sms['body'],
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.white.withOpacity(0.8),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityBadge(bool isPhishing, double confidence) {
    Color color = isPhishing ? const Color(0xFFFF5252) : Colors.white.withOpacity(0.2);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        children: [
          Icon(isPhishing ? Symbols.report_rounded : Symbols.task_alt_rounded, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            isPhishing ? '${(confidence * 100).toInt()}% RISK' : 'SECURED',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _showAnalysisSheet(Map<String, dynamic> sms) {
    final bool isPhishing = sms['isPhishing'] == 1;
    final double confidence = sms['confidenceScore'] ?? 0.0;
    final String label = sms['label'] ?? 'Unknown';

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0B101E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ANALYSIS REPORT',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: const Color(0xFFFFB95F),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Symbols.close_rounded, color: Colors.white60),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Threat Analysis: Smishing',
              style: GoogleFonts.manrope(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'From: ${sms['sender']}',
              style: GoogleFonts.inter(fontSize: 14, color: Colors.white.withOpacity(0.6)),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF131B2E),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isPhishing ? const Color(0xFFFF5252).withOpacity(0.2) : const Color(0xFF4EDEA3).withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI VERDICT', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white54)),
                          Text(label.toUpperCase(), style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w900, color: isPhishing ? const Color(0xFFFF5252) : const Color(0xFF4EDEA3))),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('CONFIDENCE', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white54)),
                          Text('${(confidence * 100).toInt()}%', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: LinearProgressIndicator(
                      value: confidence,
                      backgroundColor: Colors.white.withOpacity(0.05),
                      color: isPhishing ? const Color(0xFFFF5252) : const Color(0xFF4EDEA3),
                      minHeight: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (isPhishing)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Symbols.block_rounded),
                  label: const Text('BLOCK & REPORT SMS'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5252),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
