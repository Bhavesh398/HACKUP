import 'phishing_ai_service.dart';

enum ScanStatus { success, processing, error }

class UrlScanResult {
  final String url;
  final int maliciousCount;
  final int suspiciousCount;
  final int harmlessCount;
  final int totalEngines;
  final List<String> reasons;
  final String verdict;
  final ScanStatus status;

  UrlScanResult({
    required this.url,
    required this.maliciousCount,
    required this.suspiciousCount,
    required this.harmlessCount,
    required this.totalEngines,
    required this.reasons,
    required this.verdict,
    this.status = ScanStatus.success,
  });

  double get riskPercentage {
    if (totalEngines == 0) return 0.0;
    return (maliciousCount + (suspiciousCount * 0.5)) / totalEngines;
  }
}

class UrlScannerService {
  static Future<UrlScanResult> scanUrl(String url) async {
    // Perform 100% Local Heuristic Analysis
    final PhishingAiResult localResult = LocalSecurityEngine.analyze(url);
    
    // Map Local Result to the UI-friendly UrlScanResult format
    String verdict = localResult.isPhishing ? 'DANGEROUS' : 'SAFE';
    List<String> reasons = [];

    if (localResult.isPhishing) {
      reasons.add('Suspicious link structure detected by KavachX Shield.');
      if (localResult.confidenceScore > 0.8) {
        reasons.add('High-confidence phishing pattern matched.');
      }
    } else {
      reasons.add('No immediate phishing signatures found in the URL.');
    }

    // Heuristics for common malicious patterns not in keywords
    if (url.toLowerCase().contains('.tk') || url.toLowerCase().contains('.ml') || url.toLowerCase().contains('.gq')) {
      reasons.add('Unusual top-level domain discovered.');
      verdict = 'SUSPICIOUS';
    }

    if (url.startsWith('http://')) {
      reasons.add('Insecure connection detected (No HTTPS).');
      verdict = 'SUSPICIOUS';
    }

    return UrlScanResult(
      url: url,
      maliciousCount: localResult.isPhishing ? 1 : 0,
      suspiciousCount: verdict == 'SUSPICIOUS' ? 1 : 0,
      harmlessCount: localResult.isPhishing ? 0 : 1,
      totalEngines: 1, // Representing the local KavachX engine
      reasons: reasons,
      verdict: verdict,
      status: ScanStatus.success,
    );
  }
}
