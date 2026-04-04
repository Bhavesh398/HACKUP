class PhishingAiResult {
  final bool isPhishing;
  final double confidenceScore;
  final String label;

  PhishingAiResult({
    required this.isPhishing,
    required this.confidenceScore,
    required this.label,
  });
}

class LocalSecurityEngine {
  // A local rule-based security engine that scans for phishing without any API calls.
  // This ensures 100% privacy and zero latency.
  
  static final List<String> _highRiskKeywords = [
    'immediate', 'action required', 'account blocked', 'verify', 'password',
    'win', 'prize', 'winner', 'lottery', 'congratulations', 'claimed',
    'bank', 'transaction', 'unauthorized', 'secure', 'login', 'update',
    'urgent', 'suspicious', 'alert', 'expired', 'renew', 'refill',
    'hacked', 'security breach', 'risk', 'danger', 'stop', 'limit',
    'gift card', 'voucher', 'credit', 'debit', 'card', 'payment', 'failed',
    'otp', 'one time password', 'verification code', 'code', 'token'
  ];

  static final List<String> _suspiciousLinkPatterns = [
    'bit.ly', 't.co', 'tinyurl.com', 'is.gd', 'goo.gl', 'shorte.st',
    'ip-address', 'http://', 'wa.me', 'v.ht', 'buff.ly', 'ow.ly'
  ];

  static PhishingAiResult analyze(String text) {
    if (text.isEmpty) return PhishingAiResult(isPhishing: false, confidenceScore: 0.0, label: 'Safe');

    final String lowerText = text.toLowerCase();
    int riskScore = 0;
    int maxPossibleScore = 15;

    // 1. Keyword Scanning (Weight: 2 per match)
    for (var keyword in _highRiskKeywords) {
      if (lowerText.contains(keyword)) {
        riskScore += 2;
      }
    }

    // 2. Suspicious Link Detection (Weight: 5 per match)
    for (var pattern in _suspiciousLinkPatterns) {
      if (lowerText.contains(pattern)) {
        riskScore += 5;
      }
    }

    // 3. Urgency Check (Weight: 3 if multiple exclamation marks)
    if (lowerText.contains('!!!') || lowerText.contains('??')) {
      riskScore += 3;
    }

    // 4. Currency / Money Symbols (Weight: 2)
    // We use a raw string to avoid '$' interpolation issues
    if (lowerText.contains(r'$') || lowerText.contains('€') || lowerText.contains('£')) {
      riskScore += 2;
    }

    // Calculate Final Probability
    double finalScore = (riskScore / maxPossibleScore).clamp(0.0, 0.99);
    bool isPhishing = finalScore > 0.45; // Threshold for phishing

    return PhishingAiResult(
      isPhishing: isPhishing,
      confidenceScore: finalScore,
      label: isPhishing ? 'Phishing' : 'Safe',
    );
  }
}

class HuggingFaceService {
  // Legacy support - now using LocalSecurityEngine for privacy
  static Future<PhishingAiResult?> analyzeEmail({
    required String sender,
    required String subject,
    required String body,
  }) async {
    return LocalSecurityEngine.analyze('$sender $subject $body');
  }

  static Future<PhishingAiResult?> analyzeSms(String body) async {
    return LocalSecurityEngine.analyze(body);
  }
}
