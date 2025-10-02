import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_router.dart';

// 🔑 Supabase 
const supabaseUrl = 'https://dxpmyeoebdoolpffuyrr.supabase.co';
const supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImR4cG15ZW9lYmRvb2xwZmZ1eXJyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTcwMTc5NDQsImV4cCI6MjA3MjU5Mzk0NH0.qpNvFZtiNy3b1cK--BwMnJJzOZmZIPUEVRUKERp2VlU';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      colorSchemeSeed: Colors.teal,
    );

    return MaterialApp.router(
      title: 'Expense Sharing App',
      theme: base.copyWith(
        
        cardTheme: CardThemeData(
          elevation: 4,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      routerConfig: buildRouter(),
    );
  }
}
