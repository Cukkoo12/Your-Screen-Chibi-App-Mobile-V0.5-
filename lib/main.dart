import 'package:material_ui/material_ui.dart';
import 'overlay/overlay_entry.dart';
import 'screens/home_screen.dart';

/// Main app entry point (launches the Control Hub & Preview Playground).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YourScreenChibiApp());
}

/// Separate Dart entry point invoked by Android's ChibiOverlayService
/// to draw Your Screen Chibi directly on top of the wallpaper and other apps.
@pragma('vm:entry-point')
void overlayMain() {
  runOverlayApp();
}

class YourScreenChibiApp extends StatelessWidget {
  const YourScreenChibiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Your Screen Chibi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C63FF),
          brightness: Brightness.light,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
