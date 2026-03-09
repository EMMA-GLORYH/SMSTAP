import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/constants.dart';
import 'views/shared/auth_gate.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Load Environment Variables
  try {
    await dotenv.load(fileName: ".env");
    debugPrint("Environment loaded successfully.");
  } catch (e) {
    debugPrint("Error loading .env file: $e");
  }

  // 2. Initialize Supabase
  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  runApp(const SchoolAppraisalApp());
}

class SchoolAppraisalApp extends StatelessWidget {
  const SchoolAppraisalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return SessionManager(
      timeout: const Duration(minutes: 10),
      child: MaterialApp(
        title: 'SMSTAP',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.supabaseBlack,
          textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.supabaseGreen,
            primary: AppColors.supabaseGreen,
            surface: AppColors.supabaseDark,
            brightness: Brightness.dark,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: AppColors.supabaseGrey,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.supabaseGreen, width: 1.5),
            ),
          ),
        ),
        home: const AuthGate(),
      ),
    );
  }
}
// SessionManager remains as provided...

// SessionManager remains unchanged...
class SessionManager extends StatefulWidget {
  final Widget child;
  final Duration timeout;

  const SessionManager({super.key, required this.child, required this.timeout});

  @override
  State<SessionManager> createState() => _SessionManagerState();
}

class _SessionManagerState extends State<SessionManager> {
  Timer? _timer;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _listenToAuthChanges();
  }

  void _listenToAuthChanges() {
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.session != null) {
        _resetTimer();
      } else {
        _stopTimer();
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    _timer = Timer(widget.timeout, _handleLogout);
  }

  void _stopTimer() {
    _timer?.cancel();
  }

  void _handleLogout() async {
    final authService = AuthService();
    if (authService.currentUser != null) {
      debugPrint("Session Timed Out: Cleaning up database session ID...");
      await authService.signOut();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetTimer(),
      child: widget.child,
    );
  }
}