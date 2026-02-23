import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';

// Pages
import 'pages/login.dart';
import 'pages/home.dart';
import 'pages/signup.dart';
import 'pages/manageChild.dart';
import 'pages/settings.dart';
import 'pages/addChildPage.dart';
import 'pages/editChildPage.dart';
import 'pages/viewProgressPage.dart';
import 'pages/LessonSelection.dart';
import 'pages/faq.dart';



import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const MyApp());
  } catch (e, stack) {
    runApp(ErrorApp(error: e, stack: stack));
  }
}

/// Displays Firebase initialization errors
class ErrorApp extends StatelessWidget {
  final Object error;
  final StackTrace stack;

  const ErrorApp({super.key, required this.error, required this.stack});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text("Initialization Error")),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Text(
            "Error initializing Firebase:\n\n$error\n\nStack Trace:\n$stack",
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  /// Check login status using SharedPreferences
  Future<bool> _checkLoginStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('isLoggedIn') ?? false;
    } catch (e) {
      debugPrint("Error reading SharedPreferences: $e");
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DearPhonics',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.lightGreenAccent),
        useMaterial3: true,
      ),
      home: FutureBuilder<bool>(
        future: _checkLoginStatus(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          } else if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          } else if (snapshot.data == true) {
            return const HomePage();
          } else {
            return const LoginPage();
          }
        },
      ),
      routes: {
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignUpPage(),
        '/home': (context) => const HomePage(),
        '/manageChild': (context) => const ManageChildPage(),
        '/settings': (context) => const SettingsPage(),
        '/addChild': (context) => const AddChildPage(),
        '/viewProgress': (context) => const ViewProgressPage(),
        '/editChild': (context) => const EditChildPage(),
        '/LessonSelection': (context) => const LessonSelectionPage(),
        '/faq': (context) => const FAQPage(),

        // '/LessonType': (context) => const LessonTypePage(),
      },
    );
  }
}
