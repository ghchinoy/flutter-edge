import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'controllers/vision_classifier_controller.dart';
import 'ui/screens/classifier_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const MediaPipeVisionApp());
}

class MediaPipeVisionApp extends StatelessWidget {
  const MediaPipeVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<VisionClassifierController>(
      create: (_) => VisionClassifierController()..initialize(),
      child: Consumer<VisionClassifierController>(
        builder: (context, controller, _) {
          return MaterialApp(
            title: 'MediaPipe Live Vision Classifier',
            debugShowCheckedModeBanner: false,
            themeMode: controller.themeMode,

            // Light Theme
            theme: ThemeData(
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFF8FAFC),
              colorScheme: const ColorScheme.light(
                primary: Color(0xFF0284C7),
                secondary: Color(0xFF10B981),
                surface: Color(0xFFFFFFFF),
                onSurface: Color(0xFF0F172A),
              ),
              cardColor: const Color(0xFFFFFFFF),
              dividerColor: const Color(0xFFE2E8F0),
              useMaterial3: true,
              fontFamily: 'Roboto',
            ),

            // Dark Theme
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF0F172A),
              colorScheme: const ColorScheme.dark(
                primary: Color(0xFF38BDF8),
                secondary: Color(0xFF10B981),
                surface: Color(0xFF1E293B),
                onSurface: Colors.white,
              ),
              cardColor: const Color(0xFF1E293B),
              dividerColor: Colors.white10,
              useMaterial3: true,
              fontFamily: 'Roboto',
            ),

            home: const ClassifierScreen(),
          );
        },
      ),
    );
  }
}
