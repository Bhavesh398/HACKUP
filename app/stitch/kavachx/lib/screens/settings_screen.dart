import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;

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
                'Settings',
                style: GoogleFonts.manrope(
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFDAE2FD),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Configure your digital bastion. Adjust detection sensitivity and integrate secure communication channels.',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.6),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 48),

              // Shield Status Card
              _buildShieldStatusCard(),

              const SizedBox(height: 48),

              // Primary Settings
              Text(
                'GENERAL',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: const Color(0xFF4EDEA3),
                ),
              ),
              const SizedBox(height: 16),
              _buildToggleSetting(
                icon: Symbols.notifications_rounded,
                title: 'Push Notifications',
                subtitle: 'Alerts for high-risk phishing attempts',
                value: _notificationsEnabled,
                onChanged: (val) => setState(() => _notificationsEnabled = val),
              ),
              const SizedBox(height: 24),
              _buildIntegrationCard(),

              const SizedBox(height: 48),

              // Actions Section
              Text(
                'PRIVACY',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: const Color(0xFF4EDEA3),
                ),
              ),
              const SizedBox(height: 16),
              _buildPrivacyActions(),

              const SizedBox(height: 24),
              _buildStorageInsight(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShieldStatusCard() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4EDEA3).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(color: Color(0xFF4EDEA3), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'PROTECTION ACTIVE',
                        style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: const Color(0xFF4EDEA3)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Shield Status: Optimal',
                  style: GoogleFonts.manrope(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your device is currently being monitored for 12+ threat vectors.',
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withOpacity(0.5)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF4EDEA3).withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: const Icon(Symbols.shield_rounded, size: 40, color: Color(0xFF4EDEA3), fill: 1.0),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleSetting({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: const Color(0xFF222A3D), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: const Color(0xFF4EDEA3)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withOpacity(0.4))),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF4EDEA3),
            activeTrackColor: const Color(0xFF4EDEA3).withOpacity(0.2),
          ),
        ],
      ),
    );
  }

  Widget _buildIntegrationCard() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Gmail Integration',
                style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const Icon(Symbols.mail_rounded, color: Colors.white10, size: 48),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Connect your workspace to enable real-time analysis of incoming mail headers and attachments.',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withOpacity(0.4), height: 1.5),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Symbols.link_rounded),
              label: const Text('CONNECT GMAIL'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4EDEA3),
                foregroundColor: const Color(0xFF003824),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Symbols.verified_user_rounded, size: 12, color: Colors.white24),
                const SizedBox(width: 8),
                Text(
                  'POWERED BY GOOGLE OAUTH',
                  style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white24, letterSpacing: 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyActions() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFB3AD).withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Symbols.warning_rounded, color: Color(0xFFFFB3AD), size: 16),
              const SizedBox(width: 8),
              Text(
                'SECURITY MAINTENANCE',
                style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFFFFB3AD)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Privacy Actions',
            style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            'Clearing your history will permanently delete all logged detection data.',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withOpacity(0.4), height: 1.4),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Symbols.delete_sweep_rounded, size: 20),
              label: const Text('CLEAR HISTORY'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFFB3AD),
                side: const BorderSide(color: Color(0xFFFFB3AD), width: 0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageInsight() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('STORAGE STATUS', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white30)),
              const Text('18% USED', style: TextStyle(color: Color(0xFF4EDEA3), fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: 0.18,
            backgroundColor: const Color(0xFF060E20),
            color: const Color(0xFF4EDEA3),
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 16),
          Text(
            'Encrypted logs are automatically purged every 30 days to maintain maximum privacy standards.',
            style: GoogleFonts.inter(fontSize: 10, color: Colors.white24, height: 1.4),
          ),
        ],
      ),
    );
  }
}
