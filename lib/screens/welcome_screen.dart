import 'package:flutter/material.dart';
import 'main_navigation.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color ivory = Color(0xFFFFF7F3);
  static const Color blush = Color(0xFFF9E3E4);
  static const Color pink = Color(0xFFC5687E);
  static const Color darkPink = Color(0xFFAD5269);
  static const Color textColor = Color(0xFF874754);
  static const Color muted = Color(0xFF907B7C);

   void _openApp(BuildContext context, {bool login = false}) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, secondaryAnimation) =>
            MainNavigation(startWithLogin: login),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }
@override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [

                      const SizedBox(height: 12),
                      const Icon(
                        Icons.local_florist_rounded,
                        size: 43,
                        color: pink,
                      ),

                      const SizedBox(height: 9),

                      const Text(
                        'FLO BUCKET',
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 29,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 3,
                          color: darkPink,
                        ),
                      ),

                      const SizedBox(height: 9),

                      const Text(
                        'Every Flower Tells a Story.',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 2,
                          color: muted,
                        ),
                      ),

                      SizedBox(
                        height: 350,
                        width: double.infinity,
                        child: Stack(
                          children: [
                            Positioned(
                              right: -65,
                              top: 40,
                              child: Container(
                                width: 280,
                                height: 280,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: blush.withValues(alpha: 0.65),
                                ),
                              ),
                            ),

                            const Positioned(
                              top: 35,
                              left: 12,
                              child: Icon(
                                Icons.spa_rounded,
                                size: 23,
                                color: Color(0xFFE8A2AC),
                              ),
                            ),

                            const Positioned(
                              top: 75,
                              right: 15,
                              child: Icon(
                                Icons.auto_awesome,
                                size: 20,
                                color: Color(0xFFD9A0A3),
                              ),
                            ),

                            const Positioned(
                              bottom: 12,
                              right: -5,
                              child: _BouquetArtwork(),
                            ),

                            const Positioned(
                              bottom: 38,
                              left: 5,
                              child: Icon(
                                Icons.eco_rounded,
                                size: 25,
                                color: Color(0xFFD9A0A3),
                              ),
                            ),
                          ],
                        ),
                      ),