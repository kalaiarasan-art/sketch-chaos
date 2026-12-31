import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0E1120),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await StorageService.instance.init();
  runApp(const SketchChaosApp());
}

class SketchChaosApp extends StatelessWidget {
  const SketchChaosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SketchChaos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E1120),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF5C77),
          brightness: Brightness.dark,
          primary: const Color(0xFFFF5C77),
          secondary: const Color(0xFF2EE6D6),
          tertiary: const Color(0xFFFFC847),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
