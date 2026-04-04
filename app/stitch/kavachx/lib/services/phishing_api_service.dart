import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'ai_scanner_service.dart';
import 'url_scanner_service.dart';

class PhishingAnalysis {
  final int score;
  final String label;
  final List<String> reasons;
  final double confidence;

  PhishingAnalysis({
    required this.score,
    required this.label,
    required this.reasons,
    required this.confidence,
  });

  factory PhishingAnalysis.fromJson(Map<String, dynamic> json) {
    return PhishingAnalysis(
      score: json['score'] ?? 0,
      label: json['label'] ?? 'safe',
      reasons: List<String>.from(json['reasons'] ?? []),
      confidence: (json['confidence'] ?? 0.5).toDouble(),
    );
  }

  factory PhishingAnalysis.mock(String from) {
    // Simple mock logic for demonstration
    bool isSuspicious = from.toLowerCase().contains('verify') || 
                       from.toLowerCase().contains('support') || 
                       from.toLowerCase().contains('secure');
    return PhishingAnalysis(
      score: isSuspicious ? 82 : 12,
      label: isSuspicious ? 'phishing' : 'safe',
      reasons: isSuspicious ? ['Urgent call to action', 'Suspicious sender'] : ['No threats detected'],
      confidence: 0.9,
    );
  }
}

class PhishingApiService {
  // Extract URLs from text
  static List<String> extractUrls(String text) {
    final urlRegExp = RegExp(r'(https?:\/\/[^\s]+)');
    return urlRegExp.allMatches(text).map((m) => m.group(0)!).toList();
  }

  static Future<PhishingAnalysis> analyzeEmail({
    required String subject,
    required String from,
    required String body,
  }) async {
    try {
      // 1. Extract and scan URLs first
      final urls = extractUrls(body);
      List<String> urlResults = [];
      
      for (var url in urls) {
        final res = await UrlScannerService.scanUrl(url);
        urlResults.add('URL: $url -> Verdict: ${res.verdict} (Stats: ${res.maliciousCount}/${res.totalEngines} flagged)');
      }

      // 2. Perform Contextual AI analysis
      final aiResult = await AiScannerService.analyzeContext(
        content: 'Subject: $subject\n\n$body',
        sender: from,
        urlResults: urlResults,
      );

      return PhishingAnalysis(
        score: aiResult['score'] ?? 0,
        label: aiResult['verdict'] ?? 'safe',
        reasons: List<String>.from(aiResult['reasons'] ?? []),
        confidence: (aiResult['confidence'] ?? 0.5).toDouble(),
      );
    } catch (e) {
      debugPrint('Hybrid Service Error: $e');
      // Fallback to simpler mock logic if AI/URL services fail
      return PhishingAnalysis.mock(from);
    }
  }

  static Future<PhishingAnalysis> analyzeSms({
    required String from,
    required String content,
  }) async {
     return analyzeEmail(subject: 'SMS Message', from: from, body: content);
  }
}
