import 'package:flutter/material.dart';

import 'services/notification_service.dart';
import 'screens/student_register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/student_login_screen.dart';
import 'screens/admin_login_screen.dart';

Future<void> main() async {
  // Initialize Flutter.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize notification service.
  await NotificationService.initialize();

  // Request notification permissions.
  await NotificationService.requestPermissions();

  runApp(const APSMApp());
}

class APSMApp extends StatelessWidget {
  const APSMApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'APSM',

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),

      initialRoute: '/',

      routes: {
        '/': (context) => const HomeScreen(),
        '/student-login': (context) => const StudentLoginScreen(),
        '/student-register': (context) => const StudentRegisterScreen(),
        '/admin-login': (context) => const AdminLoginScreen(),
      },
    );
  }
}
