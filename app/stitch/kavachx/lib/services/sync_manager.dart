import 'package:workmanager/workmanager.dart';
import 'gmail_api_service.dart';
import 'sms_scanner_service.dart';
import 'database_helper.dart';
import 'phishing_ai_service.dart';
import 'notification_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SyncManager {
  static Future<void> performFullSync() async {
    // Ensure .env is loaded (needed for background tasks)
    await dotenv.load(fileName: ".env");
    
    await syncGmail();
    await syncSms();
  }

  static Future<void> syncGmail() async {
    try {
      final emails = await GmailApiService.fetchUnreadEmails(maxResults: 50);
      
      for (var emailData in emails) {
        final String messageId = emailData['messageId'];
        
        // 1. Check Local DB first
        final alreadyScanned = await DatabaseHelper.instance.isEmailScanned(messageId);
        if (alreadyScanned) continue;

        // 2. Call AI API only for new ones
        final result = await HuggingFaceService.analyzeEmail(
          sender: emailData['sender'],
          subject: emailData['subject'],
          body: emailData['body'],
        );

        if (result == null) continue;

        // 3. Save to DB
        await DatabaseHelper.instance.saveEmail({
          'messageId': messageId,
          'sender': emailData['sender'],
          'subject': emailData['subject'],
          'htmlBody': emailData['body'],
          'isPhishing': result.isPhishing ? 1 : 0,
          'confidenceScore': result.confidenceScore,
          'label': result.label,
          'scannedAt': DateTime.now().toIso8601String(),
        });

        // 4. Notify if Phishing
        if (result.isPhishing) {
          await NotificationService.showPhishingAlert(
            id: messageId.hashCode,
            title: '⚠️ EMAIL PHISHING ALERT',
            body: 'From: ${emailData['sender']}\nSub: ${emailData['subject']}',
            payload: messageId,
          );
        }
      }
    } catch (e) {
      print('Gmail Sync Error: $e');
    }
  }

  static Future<void> syncSms() async {
    try {
      final messages = await SmsScannerService.fetchInboxMessages(limit: 20);

      for (var sms in messages) {
        // We use a combination of sender + body + date as a pseudo-messageId
        final String messageId = 'sms_${sms.sender}_${sms.date.millisecondsSinceEpoch}';

        final alreadyScanned = await DatabaseHelper.instance.isSmsScanned(messageId);
        if (alreadyScanned) continue;

        final result = await HuggingFaceService.analyzeSms(sms.body);
        if (result == null) continue;

        await DatabaseHelper.instance.saveSms({
          'messageId': messageId,
          'sender': sms.sender,
          'body': sms.body,
          'isPhishing': result.isPhishing ? 1 : 0,
          'confidenceScore': result.confidenceScore,
          'label': result.label,
          'scannedAt': DateTime.now().toIso8601String(),
        });

        if (result.isPhishing) {
          await NotificationService.showPhishingAlert(
            id: messageId.hashCode,
            title: '🚫 SMISHING ALERT',
            body: 'From: ${sms.sender}\n${sms.body}',
            payload: messageId,
          );
        }
      }
    } catch (e) {
      print('SMS Sync Error: $e');
    }
  }
}

// Top-level callback for Workmanager
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await SyncManager.performFullSync();
    return Future.value(true);
  });
}
