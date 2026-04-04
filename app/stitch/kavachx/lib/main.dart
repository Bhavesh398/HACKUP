import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'screens/home_screen.dart';
import 'screens/email_alerts_screen.dart';
import 'screens/sms_alerts_screen.dart';
import 'screens/secure_gmail_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/qr_scanner_screen.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:workmanager/workmanager.dart';
import 'services/notification_service.dart';
import 'services/sync_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Global Services
  await dotenv.load(fileName: ".env");
  await NotificationService.init();
  
  // Register Background Guard (15 min)
  Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  Workmanager().registerPeriodicTask(
    "kavachx_security_sync",
    "kavachx_security_sync_task",
    frequency: const Duration(minutes: 15),
  );

  runApp(const KavachXApp());
}

class KavachXApp extends StatelessWidget {
  const KavachXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KavachX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1326),
        primaryColor: const Color(0xFF4EDEA3),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4EDEA3),
          secondary: Color(0xFFFFB95F),
          tertiary: Color(0xFFFFB3AD),
          surface: Color(0xFF171F33),
          surfaceContainer: Color(0xFF171F33),
          surfaceDim: Color(0xFF0B1326),
        ),
        textTheme: GoogleFonts.interTextTheme(
          ThemeData.dark().textTheme.apply(
            bodyColor: const Color(0xFFDAE2FD),
            displayColor: const Color(0xFFDAE2FD),
          ),
        ),
      ),
      home: const MainNavigationShell(),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;
  final Set<int> _loadedScreens = {0};
  late final List<Widget> _cachedScreens;

  @override
  void initState() {
    super.initState();
    _cachedScreens = [
      const HomeScreen(),
      const SecureGmailScreen(),
      const SmsAlertsScreen(),
      const QrScannerScreen(),
      const SettingsScreen(),
    ];
  }

  void _onItemTapped(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
      _loadedScreens.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: List.generate(_cachedScreens.length, (index) {
          // 1. If screen has never been visited, show empty (Lazy Loading)
          if (!_loadedScreens.contains(index)) {
            return const SizedBox.shrink();
          }
          
          // 2. Special handling for QR Scanner to manage hardware vs visibility
          if (index == 3) {
            return QrScannerScreen(isActive: _selectedIndex == 3);
          }
          
          return _cachedScreens[index];
        }),
      ),
      bottomNavigationBar: Container(
        height: 100, // Adjusted for safe area and padding
        decoration: BoxDecoration(
          color: const Color(0xFF0B1326).withOpacity(0.8),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF060E20).withOpacity(0.6),
              blurRadius: 40,
              offset: const Offset(0, -12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _onItemTapped,
            backgroundColor: Colors.transparent,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: const Color(0xFF4EDEA3),
            unselectedItemColor: Colors.white.withOpacity(0.4),
            selectedLabelStyle: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
            unselectedLabelStyle: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Symbols.home_rounded),
                label: 'HOME',
              ),
              BottomNavigationBarItem(
                icon: Icon(Symbols.verified_user_rounded),
                label: 'EMAIL GUARD',
              ),
              BottomNavigationBarItem(
                icon: Icon(Symbols.sms_failed_rounded),
                label: 'SMS',
              ),
              BottomNavigationBarItem(
                icon: Icon(Symbols.qr_code_scanner_rounded),
                label: 'SCAN QR',
              ),
              BottomNavigationBarItem(
                icon: Icon(Symbols.settings_rounded),
                label: 'SETTINGS',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
