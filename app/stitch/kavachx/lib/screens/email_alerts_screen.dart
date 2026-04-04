import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'scan_results_screen.dart';
import '../services/url_scanner_service.dart';

class EmailAlertsScreen extends StatelessWidget {
  const EmailAlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'SECURITY MONITOR',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.5,
                  color: const Color(0xFF4EDEA3),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Email Alerts',
                    style: GoogleFonts.manrope(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFDAE2FD),
                    ),
                  ),
                  _buildScanningBadge(),
                ],
              ),
              const SizedBox(height: 32),

              // Summary Section
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildRiskIndexCard(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: _buildTotalAlertsCard(),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Alert List
              _buildAlertCard(
                context: context,
                title: 'Security Update: Action Required',
                subject: 'Subject: Critical security vulnerability detected in your linked account session...',
                reason: 'Reason: Domain spoofing detected. Sender signature does not match official records.',
                time: '10m ago',
                riskScore: 98,
                riskLabel: 'High Risk',
                color: const Color(0xFFFFB3AD),
                icon: Symbols.mail_lock_rounded,
                isCritical: true,
              ),
              const SizedBox(height: 16),
              _buildAlertCard(
                context: context,
                title: 'Invoice #88291-PB Ready',
                subject: 'Subject: Your recent purchase details from Global-Retail-Express...',
                reason: 'Reason: Unusual attachment type (.zip.js) identified in incoming correspondence.',
                time: '2h ago',
                riskScore: 64,
                riskLabel: 'Medium Risk',
                color: const Color(0xFFFFB95F),
                icon: Symbols.mail_lock_rounded,
                isWarning: true,
              ),
              const SizedBox(height: 16),
              _buildAlertCard(
                context: context,
                title: 'Newsletter: The Security Brief',
                subject: 'Subject: Weekly summary of emerging threats and digital safety tips...',
                reason: 'Reason: Trusted sender verification confirmed via KavachX Whitelist.',
                time: '5h ago',
                riskScore: 12,
                riskLabel: 'Low Risk',
                color: const Color(0xFF4EDEA3),
                icon: Symbols.mail_lock_rounded,
                isSafe: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanningBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF222A3D),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Symbols.verified_user_rounded, size: 14, color: Color(0xFF4EDEA3)),
          const SizedBox(width: 8),
          Text(
            'SCANNING ACTIVE',
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskIndexCard() {
    return Container(
      constraints: const BoxConstraints(minHeight: 140),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'WEEKLY RISK INDEX',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: Colors.white.withOpacity(0.4),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Stable Environment',
                style: GoogleFonts.manrope(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              Symbols.shield_with_heart_rounded,
              size: 100,
              color: Colors.white.withOpacity(0.05),
              fill: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalAlertsCard() {
    return Container(
      constraints: const BoxConstraints(minHeight: 140),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'TOTAL ALERTS',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: const Color(0xFF003824).withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '24',
            style: GoogleFonts.manrope(
              fontSize: 48,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF003824),
            ),
          ),
          Text(
            'Last 48 Hours',
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF003824).withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard({
    required BuildContext context,
    required String title,
    required String subject,
    required String reason,
    required String time,
    required int riskScore,
    required String riskLabel,
    required Color color,
    required IconData icon,
    bool isCritical = false,
    bool isWarning = false,
    bool isSafe = false,
  }) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ScanResultsScreen(
              result: UrlScanResult(
                url: 'https://security-verify.kavachx.net/session-check',
                maliciousCount: riskScore > 70 ? 8 : (riskScore > 30 ? 2 : 0),
                suspiciousCount: riskScore > 30 ? 3 : 0,
                harmlessCount: 60,
                totalEngines: 71,
                reasons: [reason],
                verdict: riskScore > 70 ? 'DANGEROUS' : (riskScore > 30 ? 'SUSPICIOUS' : 'SAFE'),
              ),
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: const Color(0xFF131B2E),
          borderRadius: BorderRadius.circular(24),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 1.5,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              time,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: Colors.white.withOpacity(0.4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withOpacity(isCritical ? 1.0 : 0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: color.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isCritical ? Symbols.priority_high : (isWarning ? Symbols.warning : Symbols.check_circle),
                                    size: 14,
                                    color: isCritical ? const Color(0xFF410004) : color,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$riskLabel: $riskScore',
                                    style: GoogleFonts.inter(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      color: isCritical ? const Color(0xFF410004) : color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        height: 1.5,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          isCritical ? Symbols.report : (isWarning ? Symbols.help : Symbols.verified),
                          size: 16,
                          color: color,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reason,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              const Icon(Symbols.chevron_right, color: Colors.white30),
            ],
          ),
        ),
      ),
    );
  }
}
