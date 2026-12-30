import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Instantaneous, orientation-aware brand splash screen for GalaxyThuo POS.
/// Displays the user-crafted portrait or landscape artwork with 0 unnecessary delay.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Keep status bar and navigation bar clean and immersive
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));

    // Snappy, non-blocking launch transition (650ms)
    _timer = Timer(const Duration(milliseconds: 650), _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    context.go('/');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.orientationOf(context);
    final assetPath = orientation == Orientation.portrait
        ? 'assets/images/splash_portrait.png'
        : 'assets/images/splash_landscape.png';

    return Scaffold(
      backgroundColor: const Color(0xFF1C1917),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Any tap instantly dismisses the splash with zero delay
        onTap: _navigateNext,
        child: Image.asset(
          assetPath,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (_, _, _) => const Center(
            child: Text(
              'GalaxyThuo',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFFF59E0B),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
