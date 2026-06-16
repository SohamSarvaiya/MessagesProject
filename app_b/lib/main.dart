import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firebase_options.dart';

// ─────────────────────────────────────────────────────────────
// Global plugin instance — must be top-level for background use
// ─────────────────────────────────────────────────────────────
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// Full-screen notification channel
const AndroidNotificationChannel fullScreenChannel = AndroidNotificationChannel(
  'full_screen_channel',       // id — must match what App A sends
  'Full Screen Notifications', // name
  description: 'Full-screen notification channel for incoming messages',
  importance: Importance.max,
  playSound: true,
);

// ─────────────────────────────────────────────────────────────
// Background message handler (runs in separate Isolate)
// Must be top-level function
// ─────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _showFullScreenNotification(message);
}

// ─────────────────────────────────────────────────────────────
// Show full-screen notification helper
// ─────────────────────────────────────────────────────────────
Future<void> _showFullScreenNotification(RemoteMessage message) async {
  final title = message.data['title'] ??
      message.notification?.title ??
      'Message from App A';
  final body = message.data['body'] ??
      message.notification?.body ??
      'No message content';

  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'full_screen_channel',
    'Full Screen Notifications',
    channelDescription: 'Full-screen notification for incoming messages',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,           // ← KEY: triggers full-screen on Android
    category: AndroidNotificationCategory.call,
    visibility: NotificationVisibility.public,
    autoCancel: false,
    ongoing: false,
    playSound: true,
    enableVibration: true,
    colorized: true,
    color: Color(0xFF4CAF50),
  );

  const NotificationDetails details = NotificationDetails(
    android: androidDetails,
  );

  await flutterLocalNotificationsPlugin.show(
    message.hashCode,
    title,
    body,
    details,
    payload: body, // passed to onDidReceiveNotificationResponse
  );
}

// ─────────────────────────────────────────────────────────────
// main()
// ─────────────────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 2. Background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 3. Local notifications init
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
  );

  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      // User tapped on the notification — navigate to full-screen page
      final payload = response.payload ?? '';
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => FullScreenMessagePage(message: payload),
        ),
      );
    },
  );

  // 4. Create notification channel (Android 8+)
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(fullScreenChannel);

  // 5. Request permissions
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    criticalAlert: true,
  );

  // 6. Foreground notification presentation
  await FirebaseMessaging.instance
      .setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );

  runApp(const AppB());
}

// Global navigator key for navigation from background
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ─────────────────────────────────────────────────────────────
// App Widget
// ─────────────────────────────────────────────────────────────
class AppB extends StatelessWidget {
  const AppB({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App B - Receiver',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const ReceiverHomePage(),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Home Page (shown when app is open)
// ─────────────────────────────────────────────────────────────
class ReceiverHomePage extends StatefulWidget {
  const ReceiverHomePage({super.key});

  @override
  State<ReceiverHomePage> createState() => _ReceiverHomePageState();
}

class _ReceiverHomePageState extends State<ReceiverHomePage> {
  String? _myToken;
  final List<Map<String, String>> _receivedMessages = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Get this device's FCM token
    final token = await FirebaseMessaging.instance.getToken();
    setState(() => _myToken = token);
    debugPrint('App B Token: $token');

    // Handle notification that OPENED the app from terminated state
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleMessage(initialMessage, fromBackground: true);
    }

    // Handle notification that opened app from background state
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleMessage(message, fromBackground: true);
    });

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleMessage(message, fromBackground: false);
      // Show local notification even in foreground for consistency
      _showFullScreenNotification(message);
    });
  }

  void _handleMessage(RemoteMessage message, {required bool fromBackground}) {
    final title = message.data['title'] ??
        message.notification?.title ??
        'Message from App A';
    final body = message.data['body'] ??
        message.notification?.body ??
        'No content';

    setState(() {
      _receivedMessages.insert(0, {
        'title': title,
        'body': body,
        'time': DateTime.now().toString().substring(0, 19),
      });
    });

    // Navigate to full-screen page
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => FullScreenMessagePage(message: body),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App B — Message Receiver'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // My Token Card
            Card(
              color: Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📱 My FCM Token (copy this into App A):',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      _myToken ?? 'Loading token...',
                      style: const TextStyle(
                        fontSize: 10,
                        fontFamily: 'monospace',
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.wifi, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    'Listening for notifications...',
                    style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Message history
            const Text(
              'Received Messages:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            Expanded(
              child: _receivedMessages.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_none, size: 60, color: Colors.grey),
                          SizedBox(height: 12),
                          Text(
                            'No messages yet.\nSend one from App A!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _receivedMessages.length,
                      itemBuilder: (context, index) {
                        final msg = _receivedMessages[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.message, color: Colors.green),
                            title: Text(msg['body'] ?? ''),
                            subtitle: Text(msg['time'] ?? ''),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FullScreenMessagePage(
                                    message: msg['body'] ?? '',
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Full Screen Message Page
// Shown when notification arrives (full-screen intent)
// ─────────────────────────────────────────────────────────────
class FullScreenMessagePage extends StatelessWidget {
  final String message;

  const FullScreenMessagePage({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green[700],
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Icon
              const Icon(
                Icons.message_rounded,
                size: 80,
                color: Colors.white,
              ),
              const SizedBox(height: 24),

              // Title
              const Text(
                'Message from App A',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),

              // Message Body
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // Dismiss Button
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.green[700],
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'DISMISS',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
