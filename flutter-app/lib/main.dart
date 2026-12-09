import 'package:flutter/material.dart';

import 'screens/auth_screens.dart';
import 'screens/home.dart';
import 'session.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  app.boot();
  runApp(const PosApp());
}

class PosApp extends StatelessWidget {
  const PosApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF16A34A), primary: const Color(0xFF16A34A));
    return MaterialApp(
      title: 'POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF2F7F3),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), isDense: true),
        cardTheme: const CardThemeData(color: Colors.white, surfaceTintColor: Colors.white, margin: EdgeInsets.zero),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF14532D), foregroundColor: Colors.white),
      ),
      home: ListenableBuilder(
        listenable: app,
        builder: (context, _) => switch (app.phase) {
          Phase.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
          Phase.error => FatalScreen(message: app.fatal ?? 'Something went wrong.'),
          Phase.signedOut => const LoginScreen(),
          Phase.needsStore => const RegisterScreen(finishing: true),
          Phase.setupIncomplete => const SetupOnWebScreen(),
          Phase.ready => const HomeShell(),
        },
      ),
    );
  }
}
