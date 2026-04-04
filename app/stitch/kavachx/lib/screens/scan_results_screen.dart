import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'dart:math' as math;
import 'dart:async';
import '../services/url_scanner_service.dart';

class ScanResultsScreen extends StatefulWidget {
  final UrlScanResult result;
  const ScanResultsScreen({super.key, required this.result});

  @override
  State<ScanResultsScreen> createState() => _ScanResultsScreenState();
}

class _ScanResultsScreenState extends State<ScanResultsScreen> with TickerProviderStateMixin {
  late AnimationController _progressController;
  late AnimationController _rotationController;
  late UrlScanResult _currentResult;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();

    _currentResult = widget.result;

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    
    if (_currentResult.status == ScanStatus.processing) {
      _rotationController.repeat();
      _startPolling();
    }
  }

  int _pollingCount = 0;
  final int _maxPollingAttempts = 12; // 12 attempts * 5s = 60s timeout

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      _pollingCount++;
      
      if (!mounted) {
        timer.cancel();
        return;
      }

      try {
        final updatedResult = await UrlScannerService.scanUrl(_currentResult.url);
        
        if (!mounted) {
          timer.cancel();
          return;
        }

        // If result finished OR timeout reached
        if (updatedResult.status != ScanStatus.processing || _pollingCount >= _maxPollingAttempts) {
          timer.cancel();
          setState(() {
            _currentResult = updatedResult;
            _rotationController.stop();
          });
        } else {
          // Keep internal state updated while processing
          setState(() {
            _currentResult = updatedResult;
          });
        }
      } catch (e) {
        if (_pollingCount >= _maxPollingAttempts) {
          timer.cancel();
          if (mounted) _rotationController.stop();
        }
      }
    });
  }

  @override
  void dispose() {
    _progressController.dispose();
    _rotationController.dispose();
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _currentResult;
    
    // UI Logic based on Status and Verdict
    Color mainColor = const Color(0xFF4EDEA3); // Default Safe Green
    String riskLabel = (result.status == ScanStatus.processing) ? 'ANALYZING' : (result.status == ScanStatus.error ? 'ERROR' : 'LOW RISK');
    String title = 'No Threats Detected';
    String description = 'The analyzed content does not show any patterns consistent with phishing or malicious campaigns.';
    IconData statusIcon = Symbols.check_circle_rounded;

    if (result.status == ScanStatus.processing) {
      mainColor = const Color(0xFF00E5FF); // Electric Cyan for Processing
      title = 'AI Analytic Sync';
      description = 'KavachX AI is performing a deep-packet inspection and cross-referencing this vector with 70+ security databases.';
      statusIcon = Symbols.sync_rounded;
    } else if (result.status == ScanStatus.error) {
      mainColor = const Color(0xFFFFB300); // Amber for Error
      title = 'Telemetry Failure';
      description = result.reasons.first;
      statusIcon = Symbols.error_rounded;
    } else if (result.maliciousCount > 0) {
      mainColor = const Color(0xFFFF4848); // High Risk Red
      riskLabel = 'HIGH RISK';
      title = 'Phishing Attempt Detected';
      description = 'The analyzed content contains structural patterns consistent with high-risk phishing campaigns targeting users.';
      statusIcon = Symbols.warning_rounded;
    } else if (result.suspiciousCount > 0) {
      mainColor = const Color(0xFFFFB95F); // Medium Risk Orange
      riskLabel = 'SUSPICIOUS';
      title = 'Suspicious Activity Found';
      description = 'While not clearly malicious, this content uses patterns often associated with deceptive practices.';
      statusIcon = Symbols.help_rounded;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0B1326),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Symbols.arrow_back_rounded, color: mainColor),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Symbols.security_rounded, color: mainColor, size: 24),
            const SizedBox(width: 8),
            Text(
              'KAVACHX',
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: mainColor,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Symbols.account_circle_rounded, color: Colors.white60),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          children: [
            // 1. Ring Gauge (Indeterminate if processing)
            _buildCircularGauge(result.status == ScanStatus.processing ? 0.3 : result.riskPercentage, mainColor, isIndeterminate: result.status == ScanStatus.processing),

            const SizedBox(height: 24),

            // 2. Risk Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: mainColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: mainColor.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 14, color: mainColor),
                  const SizedBox(width: 8),
                  Text(
                    riskLabel,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: mainColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 3. Title & Description
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              description,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.white.withOpacity(0.6),
                height: 1.6,
              ),
            ),

            const SizedBox(height: 48),

            // 4. Risk Analysis Details
            _buildAnalysisCard(result, mainColor),

            const SizedBox(height: 24),

            // 5. Recommended Actions
            _buildRecommendedCard(mainColor),

            const SizedBox(height: 24),

            // 6. Metadata Footprint
            _buildMetadataGrid(result, mainColor),

            const SizedBox(height: 40),

            // 7. Footer Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F1E29),
                  foregroundColor: mainColor,
                  side: BorderSide(color: mainColor, width: 0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                ),
                child: Text(
                  result.status == ScanStatus.processing ? 'MONITOR SYNC' : 'KEEP ME SAFE',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularGauge(double risk, Color color, {bool isIndeterminate = false}) {
    return AnimatedBuilder(
      animation: _progressController,
      builder: (context, child) {
        return SizedBox(
          width: 240,
          height: 240,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isIndeterminate)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 2 * math.pi),
                  duration: const Duration(seconds: 2),
                  builder: (context, value, child) {
                    return Transform.rotate(
                      angle: value,
                      child: CustomPaint(
                        size: const Size(240, 240),
                        painter: _RingPainter(0.2, color, isIndeterminate: true),
                      ),
                    );
                  },
                  onEnd: () {}, // Handled by repeating if needed, but let's use a simpler approach
                )
              else
                CustomPaint(
                  size: const Size(240, 240),
                  painter: _RingPainter(risk * _progressController.value, color),
                ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isIndeterminate ? '...' : '${(risk * 100).toInt()}%',
                    style: GoogleFonts.manrope(
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                  Text(
                    isIndeterminate ? 'SYNCING...' : 'RISK LEVEL',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: color.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnalysisCard(UrlScanResult result, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Symbols.list_alt_rounded, color: const Color(0xFFFFB95F), size: 24),
              const SizedBox(width: 12),
              Text(
                'Risk Analysis Details',
                style: GoogleFonts.manrope(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (result.reasons.isEmpty)
             _buildBulletItem('No Anomalies Found', 'KavachX AI has confirmed that this vector does not match known threat signatures.', color)
          else
            ...result.reasons.map((r) => _buildBulletItem(
              r.split(':').first, 
              r.contains(':') ? r.split(':').last.trim() : 'Aggregated threat signature matches known patterns in our database.',
              color,
            )),
          
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('What this means ›', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF4EDEA3))),
              Text('Intelligence: VT Core', style: GoogleFonts.inter(fontSize: 12, color: Colors.white38)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBulletItem(String title, String desc, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 4),
                Text(desc, style: GoogleFonts.inter(fontSize: 13, color: Colors.white38, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendedCard(Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recommended',
            style: GoogleFonts.manrope(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            'Immediate protective measures recommended by the bastion.',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.white38),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Symbols.block_rounded, size: 20),
              label: const Text('Block Sender'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF4848),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Symbols.report_rounded, size: 20),
              label: const Text('Report Threat'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF222B3E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataGrid(UrlScanResult result, Color mainColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF121A2B),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Symbols.query_stats_rounded, color: Color(0xFF4EDEA3), size: 18),
                  const SizedBox(width: 12),
                  Text(
                    'Metadata Footprint',
                    style: GoogleFonts.manrope(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ],
              ),
              Text(
                'LIVE\nTELEMETRY',
                style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white24, letterSpacing: 1),
              ),
            ],
          ),
          const SizedBox(height: 32),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.2,
            mainAxisSpacing: 24,
            children: [
              _buildDataCell('SCANNED URL', result.url.length > 25 ? '${result.url.substring(0, 22)}...' : result.url),
              _buildDataCell('ANALYSIS STATS', '${result.maliciousCount}/${result.totalEngines} Engines'),
              _buildDataCell('ENCRYPTED', result.url.startsWith('https') ? 'SSL/TLS' : 'PLAIN TEXT', valueColor: result.url.startsWith('https') ? const Color(0xFF4EDEA3) : const Color(0xFFFF4848)),
              _buildDataCell('RISK INDEX', (result.riskPercentage * 100).toStringAsFixed(1), valueColor: mainColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDataCell(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white24, letterSpacing: 1)),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w900, color: valueColor ?? Colors.white)),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isIndeterminate;

  _RingPainter(this.progress, this.color, {this.isIndeterminate = false});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;
    
    final bgPaint = Paint()
      ..color = const Color(0xFF171F33)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14;

    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );

    // Subtle Glow
    final glowPaint = Paint()
      ..color = color.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
