import 'dart:convert';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/gmail/v1.dart';
import 'package:googleapis_auth/googleapis_auth.dart' as auth show AuthClient;

class GmailApiService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '133793227624-r7oefo604ge3cg2dh2n6dq8n9ubfkfq8.apps.googleusercontent.com',
    scopes: [
      'email',
      GmailApi.gmailReadonlyScope,
    ],
  );

  static Future<GoogleSignInAccount?> signIn() async {
    return await _googleSignIn.signIn();
  }

  static Future<List<Map<String, dynamic>>> fetchUnreadEmails({int maxResults = 50}) async {
    final GoogleSignInAccount? account = await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn();
    if (account == null) return [];

    final auth.AuthClient? client = await _googleSignIn.authenticatedClient();
    if (client == null) return [];

    final GmailApi gmailApi = GmailApi(client);
    final ListMessagesResponse results = await gmailApi.users.messages.list(
      'me',
      q: 'is:unread',
      maxResults: maxResults,
    );

    final List<Map<String, dynamic>> emails = [];
    final List<Message>? messages = results.messages;

    if (messages != null) {
      for (var m in messages) {
        final Message detail = await gmailApi.users.messages.get('me', m.id!);
        final payload = detail.payload;
        final headers = payload?.headers;

        String sender = 'Unknown';
        String subject = 'No Subject';
        
        if (headers != null) {
          for (var header in headers) {
            if (header.name == 'From') sender = header.value ?? sender;
            if (header.name == 'Subject') subject = header.value ?? subject;
          }
        }

        // Deep Body Extraction
        String body = _extractBody(payload);
        if (body.isEmpty) body = detail.snippet ?? '';
        
        emails.add({
          'messageId': m.id!,
          'sender': sender,
          'subject': subject,
          'body': body,
          'date': DateTime.now().toIso8601String(),
        });
      }
    }

    return emails;
  }

  static String _extractBody(MessagePart? part) {
    if (part == null) return '';
    
    // Check if this part has a body directly (plain/html)
    if (part.body?.data != null) {
      return _decodeBase64(part.body!.data!);
    }

    // Recursively check sub-parts
    if (part.parts != null) {
      for (var subPart in part.parts!) {
        final result = _extractBody(subPart);
        if (result.isNotEmpty) return result;
      }
    }

    return '';
  }

  static String _decodeBase64(String data) {
    try {
      // Gmail uses Base64URL format (replaces + with - and / with _)
      String normalized = data.replaceAll('-', '+').replaceAll('_', '/');
      while (normalized.length % 4 != 0) {
        normalized += '=';
      }
      return utf8.decode(base64.decode(normalized));
    } catch (e) {
      return '';
    }
  }
}
