import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AppA());
}

class AppA extends StatelessWidget {
  const AppA({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App A - Sender',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const SenderPage(),
    );
  }
}

class SenderPage extends StatefulWidget {
  const SenderPage({super.key});

  @override
  State<SenderPage> createState() => _SenderPageState();
}

class _SenderPageState extends State<SenderPage> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  bool _isSending = false;
  String _status = '';
  String? _myToken;

  // ─────────────────────────────────────────────────────────────
  // IMPORTANT: Fill these two values from your Firebase project
  // ─────────────────────────────────────────────────────────────
  //
  // 1. PROJECT_ID → Firebase Console → Project Settings → General
  //    → "Project ID" field (e.g. "messagingapp-e7334")
  //
  // 2. SERVICE_ACCOUNT_JSON → Firebase Console → Project Settings
  //    → Service accounts tab → "Generate new private key" button
  //    → Download the JSON file → paste its full contents below
  //    (between the single quotes, replacing the placeholder)
  //
  static const String _projectId = 'YOUR_PROJECT_ID_HERE';

  // Paste the FULL contents of your service account JSON here:
  static const String _serviceAccountJson = '''
{
  "type": "service_account",
  "project_id": "YOUR_PROJECT_ID",
  "private_key_id": "YOUR_KEY_ID",
  "private_key": "-----BEGIN RSA PRIVATE KEY-----\\nYOUR_PRIVATE_KEY\\n-----END RSA PRIVATE KEY-----\\n",
  "client_email": "firebase-adminsdk-xxxx@YOUR_PROJECT_ID.iam.gserviceaccount.com",
  "client_id": "YOUR_CLIENT_ID",
  "auth_uri": "https://accounts.google.com/o/oauth2/auth",
  "token_uri": "https://oauth2.googleapis.com/token"
}
''';

  @override
  void initState() {
    super.initState();
    _getMyToken();
  }

  Future<void> _getMyToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    setState(() => _myToken = token);
  }

  /// Step 1: Get OAuth2 access token using Service Account credentials
  Future<String?> _getAccessToken() async {
    try {
      final creds = jsonDecode(_serviceAccountJson);
      final clientEmail = creds['client_email'] as String;
      final privateKeyRaw = creds['private_key'] as String;

      // Build JWT
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final header = base64Url.encode(utf8.encode(jsonEncode({
        'alg': 'RS256',
        'typ': 'JWT',
      }))).replaceAll('=', '');

      final payload = base64Url.encode(utf8.encode(jsonEncode({
        'iss': clientEmail,
        'scope': 'https://www.googleapis.com/auth/firebase.messaging',
        'aud': 'https://oauth2.googleapis.com/token',
        'iat': now,
        'exp': now + 3600,
      }))).replaceAll('=', '');

      // NOTE: Dart does not have built-in RSA signing.
      // We use a workaround: call a small Cloud Function or use
      // the googleapis_auth package. See README for full setup.
      //
      // For a quick test without Cloud Functions, use the
      // access_token approach described in README Step 3B.
      setState(() => _status = '⚠️ See README: JWT signing requires googleapis_auth package.\nAdd it to pubspec.yaml and follow Step 3B in README.');
      return null;
    } catch (e) {
      setState(() => _status = '❌ Token error: $e');
      return null;
    }
  }

  /// Send using FCM V1 API with a pre-generated access token
  Future<void> _sendNotification() async {
    final message = _messageController.text.trim();
    final recipientToken = _tokenController.text.trim();
    final accessToken = _accessTokenController.text.trim();

    if (message.isEmpty) {
      setState(() => _status = '⚠️ Please enter a message.');
      return;
    }
    if (recipientToken.isEmpty) {
      setState(() => _status = '⚠️ Please enter App B\'s FCM token.');
      return;
    }
    if (accessToken.isEmpty) {
      setState(() => _status = '⚠️ Please enter an OAuth2 access token.\nSee instructions on screen.');
      return;
    }

    setState(() { _isSending = true; _status = 'Sending...'; });

    try {
      final response = await http.post(
        Uri.parse(
          'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'message': {
            'token': recipientToken,
            'notification': {
              'title': 'Message from App A',
              'body': message,
            },
            'android': {
              'priority': 'high',
              'notification': {
                'channel_id': 'full_screen_channel',
                'notification_priority': 'PRIORITY_MAX',
                'visibility': 'PUBLIC',
                'default_sound': true,
                'default_vibrate_timings': true,
              },
            },
            'data': {
              'title': 'Message from App A',
              'body': message,
            },
          },
        }),
      );

      if (response.statusCode == 200) {
        setState(() => _status = '✅ Notification sent successfully!');
      } else {
        setState(() => _status = '❌ Error ${response.statusCode}:\n${response.body}');
      }
    } catch (e) {
      setState(() => _status = '❌ Exception: $e');
    } finally {
      setState(() => _isSending = false);
    }
  }

  final TextEditingController _accessTokenController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App A — Message Sender'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // My Token
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('My FCM Token (App A):',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 4),
                    SelectableText(
                      _myToken ?? 'Loading...',
                      style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // How-to card
            Card(
              color: Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('How to get OAuth2 Access Token:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    SizedBox(height: 6),
                    Text('1. Go to: https://developers.google.com/oauthplayground', style: TextStyle(fontSize: 12)),
                    Text('2. In Step 1, paste this scope:', style: TextStyle(fontSize: 12)),
                    SelectableText(
                      'https://www.googleapis.com/auth/firebase.messaging',
                      style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: Colors.blue),
                    ),
                    Text('3. Click "Authorize APIs" → sign in with your Google account', style: TextStyle(fontSize: 12)),
                    Text('4. In Step 2, click "Exchange authorization code for tokens"', style: TextStyle(fontSize: 12)),
                    Text('5. Copy the "Access token" → paste it below', style: TextStyle(fontSize: 12)),
                    Text('⚠️ Token expires after 1 hour — repeat if needed', style: TextStyle(fontSize: 12, color: Colors.orange)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Access Token input
            const Text('OAuth2 Access Token:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 6),
            TextField(
              controller: _accessTokenController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Paste your OAuth2 access token here (ya29.xxx...)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 16),

            // App B Token
            const Text('App B Device Token:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 6),
            TextField(
              controller: _tokenController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Paste App B FCM token here',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 16),

            // Message
            const Text('Message:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 6),
            TextField(
              controller: _messageController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Type your message here...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 16),

            // Send Button
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSending ? null : _sendNotification,
                icon: _isSending
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send),
                label: Text(_isSending ? 'Sending...' : 'Send Notification to App B'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Status
            if (_status.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _status.contains('✅') ? Colors.green[50] : Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _status.contains('✅') ? Colors.green : Colors.orange,
                  ),
                ),
                child: Text(_status,
                    style: TextStyle(
                      color: _status.contains('✅') ? Colors.green[800] : Colors.orange[800],
                      fontWeight: FontWeight.w500,
                    )),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _tokenController.dispose();
    _accessTokenController.dispose();
    super.dispose();
  }
}
