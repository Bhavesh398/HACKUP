import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';

class RealSmsMessage {
  final String sender;
  final String body;
  final DateTime date;

  RealSmsMessage({
    required this.sender,
    required this.body,
    required this.date,
  });
}

class SmsScannerService {
  static final SmsQuery _query = SmsQuery();

  static Future<bool> requestPermissions() async {
    var status = await Permission.sms.status;
    if (status.isDenied) {
      status = await Permission.sms.request();
    }
    
    if (status.isPermanentlyDenied) {
      // If permanently denied, take them to settings
      await openAppSettings();
      return false;
    }
    
    return status.isGranted;
  }

  static Future<List<RealSmsMessage>> fetchInboxMessages({int limit = 20}) async {
    bool hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception('SMS Permission denied');
    }

    try {
      final List<SmsMessage> messages = await _query.querySms(
        kinds: [SmsQueryKind.inbox],
        count: limit,
      );

      return messages.map((m) => RealSmsMessage(
        sender: m.address ?? 'Unknown',
        body: m.body ?? '',
        date: m.date ?? DateTime.now(),
      )).toList();
    } catch (e) {
      rethrow;
    }
  }
}
