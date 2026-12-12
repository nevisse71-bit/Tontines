import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'config/app_theme.dart';
import 'services/auth_service.dart';
import 'services/logging_service.dart';
import 'screens/splash_screen.dart';
import 'firebase_options.dart'; // أضيفي هذا السطر

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LoggingService.init();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform, // التعديل هنا
  );
  runApp(const TontinesApp());
}

class TontinesApp extends StatelessWidget {
  const TontinesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: MaterialApp(
        title: 'Tontines',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}