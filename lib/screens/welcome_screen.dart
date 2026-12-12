
import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'main_navigation.dart';

// ============================================================
// COMMIT 1: FLO BUCKET - PREMIUM WELCOME SCREEN
// ============================================================

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  static const Color ivory = Color(0xFFFFFCF8);
  static const Color cream = Color(0xFFF8F0E9);
  static const Color blush = Color(0xFFF3E1E2);
  static const Color dustyRose = Color(0xFFD69AA5);
  static const Color rose = Color(0xFFB86F83);
  static const Color deepRose = Color(0xFF925365);
  static const Color champagne = Color(0xFFC6A17D);
  static const Color darkText = Color(0xFF382B2E);
  static const Color mutedText = Color(0xFF8D7C7D);

  late final AnimationController _introController;
  late final AnimationController _floatController;
  late final AnimationController _ambientController;
  late final AnimationController _sparkleController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _floatAnimation;

  // ============================================================
  // COMMIT 2: NAVIGATION
  // ============================================================

  void _openApp(BuildContext context, {bool login = false}) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, secondaryAnimation) {
          return MainNavigation(startWithLogin: login);
        },
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.025),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(
                  begin: 0.985,
                  end: 1,
                ).animate(curved),
                child: child,
              ),
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 800),
        reverseTransitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  // ============================================================
  // COMMIT 3: ANIMATION CONFIGURATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: Curves.easeOutCubic,
      ),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(
      begin: -7,
      end: 7,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOutSine,
      ),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8500),
    )..repeat(reverse: true);

    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _introController.forward();
  }

  @override
  void dispose() {
    _introController.dispose();
    _floatController.dispose();
    _ambientController.dispose();
    _sparkleController.dispose();
    super.dispose();
  }

  // ============================================================
  // COMMIT 4: STAGGERED ENTRANCE ANIMATION
  // ============================================================

  Widget _entrance({
    required Widget child,
    required double start,
    required double end,
    Offset offset = const Offset(0, 24),
    double scale = 0.96,
    Curve curve = Curves.easeOutCubic,
  }) {
    final animation = CurvedAnimation(
      parent: _introController,
      curve: Interval(
        start,
        end,
        curve: curve,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final value = animation.value.clamp(0.0, 1.0).toDouble();

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: offset * (1 - value),
            child: Transform.scale(
              scale: scale + ((1 - scale) * value),
              child: child,
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // COMMIT 5: AMBIENT BACKGROUND ANIMATION
  // ============================================================

  Widget _ambientCircle({
    required double size,
    required Color color,
    required double phase,
  }) {
    return AnimatedBuilder(
      animation: _ambientController,
      builder: (context, child) {
        final value = math.sin(
          (_ambientController.value * math.pi * 2) + phase,
        );

        return Transform.translate(
          offset: Offset(value * 13, value * 9),
          child: Transform.scale(
            scale: 1 + (value * 0.025),
            child: child,
          ),
        );
      },
      child: _circle(size, color),
    );
  }

  // ============================================================
  // COMMIT 6: RESPONSIVE MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ivory,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          final isDesktop = width >= 1050;
          final isTablet = width >= 650 && width < 1050;

          final horizontalPadding = isDesktop
              ? 64.0
              : isTablet
                  ? 36.0
                  : 20.0;

          return ClipRect(
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFCF8),
                          Color(0xFFFFF8F4),
                          Color(0xFFF7EDE9),
                        ],
                      ),
                    ),
                  ),
                ),

                // Animated background decorations.
                Positioned(
                  top: -width * 0.12,
                  right: -width * 0.10,
                  child: _ambientCircle(
                    size: width * 0.40,
                    color: const Color(0xFFEBD3D1)
                        .withValues(alpha: 0.28),
                    phase: 0,
                  ),
                ),

                Positioned(
                  bottom: -width * 0.18,
                  left: -width * 0.12,
                  child: _ambientCircle(
                    size: width * 0.42,
                    color: const Color(0xFFE6D2C5)
                        .withValues(alpha: 0.28),
                    phase: math.pi,
                  ),
                ),

                // Decorative top line with animated shimmer.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AnimatedBuilder(
                    animation: _ambientController,
                    builder: (context, child) {
                      return Container(
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(
                              -1 + (_ambientController.value * 0.7),
                              0,
                            ),
                            end: Alignment(
                              1 + (_ambientController.value * 0.7),
                              0,
                            ),
                            colors: const [
                              champagne,
                              dustyRose,
                              deepRose,
                              champagne,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: isDesktop ? 22 : 10,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 1440,
                        ),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: isDesktop
                                ? _desktopLayout(height)
                                : _compactLayout(
                                    height,
                                    isTablet: isTablet,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  // ============================================================
  // COMMIT 7: PREMIUM BRAND HEADER
  // ============================================================

  Widget _brandHeader({bool centered = false}) {
    return Row(
      mainAxisAlignment:
          centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        AnimatedBuilder(
          animation: _ambientController,
          builder: (context, child) {
            final value = math.sin(
              _ambientController.value * math.pi * 2,
            );

            return Transform.rotate(
              angle: value * 0.045,
              child: Transform.scale(
                scale: 1 + (value * 0.035),
                child: child,
              ),
            );
          },
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF3E3E0),
              shape: BoxShape.circle,
              border: Border.all(
                color: champagne.withValues(alpha: 0.55),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: dustyRose.withValues(alpha: 0.13),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.local_florist_rounded,
              color: deepRose,
              size: 23,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'FLO BUCKET',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 21,
                fontWeight: FontWeight.w600,
                letterSpacing: 3.2,
                color: darkText,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'THE ART OF FLOWERS',
              style: TextStyle(
                fontSize: 8,
                letterSpacing: 2.4,
                color: mutedText,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // COMMIT 8: DESKTOP LAYOUT
  // ============================================================

  Widget _desktopLayout(double height) {
    final compact = height < 760;

    return Row(
      children: [
        Expanded(
          flex: 10,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 490,
              child: _desktopContent(compact),
            ),
          ),
        ),
        SizedBox(width: compact ? 20 : 40),
        Expanded(
          flex: 11,
          child: _entrance(
            start: 0.12,
            end: 0.78,
            offset: const Offset(35, 0),
            scale: 0.91,
            curve: Curves.easeOutBack,
            child: _bouquetArtwork(
              maxSize: compact ? 490 : 630,
            ),
          ),
        ),
      ],
    );
  }

  Widget _desktopContent(bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _entrance(
          start: 0.02,
          end: 0.32,
          offset: const Offset(-25, 0),
          child: _brandHeader(),
        ),

        SizedBox(height: compact ? 32 : 58),

        _entrance(
          start: 0.12,
          end: 0.42,
          offset: const Offset(-20, 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 1,
                color: champagne,
              ),
              const SizedBox(width: 12),
              const Text(
                'A LITTLE BEAUTY, A LOT OF MEANING',
                style: TextStyle(
                  color: deepRose,
                  fontSize: 9,
                  letterSpacing: 2.1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: compact ? 18 : 25),

        _entrance(
          start: 0.19,
          end: 0.52,
          offset: const Offset(0, 28),
          scale: 0.92,
          child: const Text(
            'Bloom Happier',
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 65,
              height: 1.05,
              color: darkText,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),

        _entrance(
          start: 0.27,
          end: 0.61,
          offset: const Offset(25, 15),
          scale: 0.94,
          child: const Text(
            'with Flo Bucket.',
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 54,
              height: 1.25,
              color: deepRose,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),

        SizedBox(height: compact ? 15 : 22),

        _entrance(
          start: 0.35,
          end: 0.66,
          offset: const Offset(0, 20),
          child: const SizedBox(
            width: 420,
            child: Text(
              'Every flower tells a story. Temukan rangkaian '
              'bunga pilihan yang dirangkai dengan penuh cinta '
              'untuk melengkapi setiap momen istimewa.',
              style: TextStyle(
                color: mutedText,
                fontSize: 14,
                height: 1.9,
                letterSpacing: 0.15,
              ),
            ),
          ),
        ),

        SizedBox(height: compact ? 24 : 34),

        _entrance(
          start: 0.46,
          end: 0.78,
          offset: const Offset(0, 24),
          scale: 0.94,
          child: _desktopButtons(),
        ),

        SizedBox(height: compact ? 26 : 42),

        _entrance(
          start: 0.56,
          end: 0.86,
          offset: const Offset(0, 15),
          child: Row(
            children: [
              const Icon(
                Icons.spa_outlined,
                color: champagne,
                size: 17,
              ),
              const SizedBox(width: 10),
              const Text(
                'THOUGHTFULLY CURATED, BEAUTIFULLY ARRANGED',
                style: TextStyle(
                  fontSize: 8,
                  letterSpacing: 1.5,
                  color: mutedText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // COMMIT 9: TABLET AND MOBILE RESPONSIVE LAYOUT
  // ============================================================

  Widget _compactLayout(
    double height, {
    required bool isTablet,
  }) {
    final veryShort = height < 620;
    final short = height < 740;

    final artworkSize = isTablet
        ? (short ? 300.0 : 400.0)
        : (veryShort ? 230.0 : short ? 280.0 : 350.0);

    return Column(
      children: [
        _entrance(
          start: 0.02,
          end: 0.30,
          offset: const Offset(0, -18),
          child: _brandHeader(centered: true),
        ),

        SizedBox(height: veryShort ? 2 : 8),

        Expanded(
          flex: 6,
          child: _entrance(
            start: 0.10,
            end: 0.72,
            offset: const Offset(0, 25),
            scale: 0.88,
            curve: Curves.easeOutBack,
            child: _bouquetArtwork(
              maxSize: artworkSize,
            ),
          ),
        ),

        Flexible(
          flex: 5,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: isTablet ? 650 : 430,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _entrance(
                    start: 0.28,
                    end: 0.58,
                    offset: const Offset(0, 20),
                    child: Text(
                      'Bloom Happier',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: isTablet ? 47 : 37,
                        height: 1.1,
                        color: darkText,
                      ),
                    ),
                  ),

                  _entrance(
                    start: 0.35,
                    end: 0.65,
                    offset: const Offset(0, 18),
                    scale: 0.94,
                    child: Text(
                      'with Flo Bucket.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: isTablet ? 39 : 31,
                        height: 1.2,
                        fontStyle: FontStyle.italic,
                        color: deepRose,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  _entrance(
                    start: 0.42,
                    end: 0.70,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Text(
                        'Setiap bunga memiliki cerita. Temukan '
                        'rangkaian bunga istimewa untuk momen '
                        'yang lebih bermakna.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: mutedText,
                          fontSize: isTablet ? 14 : 12,
                          height: 1.7,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 17),

                  _entrance(
                    start: 0.52,
                    end: 0.82,
                    offset: const Offset(0, 25),
                    scale: 0.94,
                    child: _compactButtons(),
                  ),

                  const SizedBox(height: 10),

                  _entrance(
                    start: 0.62,
                    end: 0.90,
                    offset: const Offset(0, 12),
                    child: const Text(
                      'THOUGHTFULLY CURATED WITH LOVE',
                      style: TextStyle(
                        fontSize: 8,
                        letterSpacing: 1.8,
                        color: mutedText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // COMMIT 10: PREMIUM BUTTONS AND INTERACTIONS
  // ============================================================

  Widget _desktopButtons() {
    return Wrap(
      spacing: 14,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 220,
          height: 54,
          child: _WelcomeHover(
            child: _primaryButton(),
          ),
        ),
        SizedBox(
          width: 205,
          height: 54,
          child: _WelcomeHover(
            child: _secondaryButton(),
          ),
        ),
      ],
    );
  }

  Widget _compactButtons() {
    return Column(
      children: [
        SizedBox(
          height: 51,
          width: double.infinity,
          child: _WelcomeHover(
            child: _primaryButton(),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          width: double.infinity,
          child: _WelcomeHover(
            child: _secondaryButton(),
          ),
        ),
      ],
    );
  }

  Widget _primaryButton() {
    return ElevatedButton(
      onPressed: () => _openApp(context, login: true),
      style: ElevatedButton.styleFrom(
        backgroundColor: deepRose,
        foregroundColor: Colors.white,
        elevation: 3,
        shadowColor: deepRose.withValues(alpha: 0.22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_outline_rounded, size: 18),
          SizedBox(width: 9),
          Text(
            'Buat Akun / Masuk',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
          SizedBox(width: 10),
          Icon(Icons.arrow_forward_rounded, size: 16),
        ],
      ),
    );
  }

  Widget _secondaryButton() {
    return OutlinedButton(
      onPressed: () => _openApp(context),
      style: OutlinedButton.styleFrom(
        foregroundColor: deepRose,
        side: const BorderSide(
          color: dustyRose,
          width: 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Jelajahi sebagai Tamu',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(width: 9),
          Icon(Icons.arrow_forward_rounded, size: 16),
        ],
      ),
    );
  }

  // ============================================================
  // COMMIT 11: FLOATING PREMIUM BOUQUET ILLUSTRATION
  // ============================================================

  Widget _bouquetArtwork({required double maxSize}) {
    return Center(
      child: AnimatedBuilder(
        animation: _floatController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _floatAnimation.value),
            child: Transform.rotate(
              angle: math.sin(
                    _floatController.value * math.pi * 2,
                  ) *
                  0.012,
              child: child,
            ),
          );
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxSize,
            maxHeight: maxSize,
          ),
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft halo with breathing animation.
                AnimatedBuilder(
                  animation: _ambientController,
                  builder: (context, child) {
                    final value = math.sin(
                      _ambientController.value * math.pi * 2,
                    );

                    return Transform.scale(
                      scale: 1 + (value * 0.035),
                      child: child,
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFEBD0D1)
                              .withValues(alpha: 0.65),
                          const Color(0xFFF5E6E1)
                              .withValues(alpha: 0.35),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // Elegant circular frame.
                FractionallySizedBox(
                  widthFactor: 0.84,
                  heightFactor: 0.84,
                  child: AnimatedBuilder(
                    animation: _ambientController,
                    builder: (context, child) {
                      final value = math.sin(
                        _ambientController.value * math.pi * 2,
                      );

                      return Transform.rotate(
                        angle: value * 0.025,
                        child: child,
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: champagne.withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),

                const Positioned.fill(
                  child: CustomPaint(
                    painter: _LuxuryBouquetPainter(),
                  ),
                ),

                Positioned(
                  top: 28,
                  right: 35,
                  child: _sparkle(22, 0),
                ),

                Positioned(
                  top: 100,
                  left: 24,
                  child: _sparkle(15, 1.5),
                ),

                Positioned(
                  bottom: 72,
                  right: 30,
                  child: _sparkle(17, 3),
                ),

                Positioned(
                  bottom: 20,
                  child: AnimatedBuilder(
                    animation: _ambientController,
                    builder: (context, child) {
                      final value = math.sin(
                        _ambientController.value * math.pi * 2,
                      );

                      return Transform.translate(
                        offset: Offset(0, value * 2.5),
                        child: child,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: ivory.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: champagne.withValues(alpha: 0.55),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: dustyRose.withValues(alpha: 0.12),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Text(
                        'FLOWERS FOR EVERY MOMENT',
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 2,
                          color: deepRose,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMIT 12: ANIMATED SPARKLES
  // ============================================================

  Widget _sparkle(double size, double phase) {
    return AnimatedBuilder(
      animation: _sparkleController,
      builder: (context, child) {
        final value = math.sin(
          (_sparkleController.value * math.pi * 2) + phase,
        );

        final scale = 0.82 + ((value + 1) * 0.12);
        final opacity = (0.42 + ((value + 1) * 0.24))
    .clamp(0.0, 1.0)
    .toDouble();

        return Opacity(
          opacity: opacity,
          child: Transform.rotate(
            angle: value * 0.25,
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
      child: Icon(
        Icons.auto_awesome,
        size: size,
        color: champagne.withValues(alpha: 0.9),
      ),
    );
  }
}

// ============================================================
// COMMIT 13: PREMIUM BUTTON HOVER AND PRESS ANIMATION
// ============================================================

class _WelcomeHover extends StatefulWidget {
  final Widget child;

  const _WelcomeHover({
    required this.child,
  });

  @override
  State<_WelcomeHover> createState() => _WelcomeHoverState();
}

class _WelcomeHoverState extends State<_WelcomeHover> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() => _hovered = true);
      },
      onExit: (_) {
        setState(() {
          _hovered = false;
          _pressed = false;
        });
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapDown: (_) {
          setState(() => _pressed = true);
        },
        onTapUp: (_) {
          setState(() => _pressed = false);
        },
        onTapCancel: () {
          setState(() => _pressed = false);
        },
        child: AnimatedScale(
          scale: _pressed
              ? 0.965
              : _hovered
                  ? 1.035
                  : 1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: const Color(0xFF925365)
                            .withValues(alpha: 0.17),
                        blurRadius: 20,
                        offset: const Offset(0, 7),
                      ),
                    ]
                  : [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// COMMIT 14: CUSTOM PAINTER - LUXURY FLORAL BOUQUET
// ============================================================

class _LuxuryBouquetPainter extends CustomPainter {
  const _LuxuryBouquetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stemPaint = Paint()
      ..color = const Color(0xFF84947B)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Stems.
    final flowers = [
      Offset(w * 0.50, h * 0.22),
      Offset(w * 0.32, h * 0.34),
      Offset(w * 0.68, h * 0.34),
      Offset(w * 0.40, h * 0.47),
      Offset(w * 0.60, h * 0.47),
    ];

    for (final flower in flowers) {
      canvas.drawLine(
        flower,
        Offset(w * 0.50, h * 0.79),
        stemPaint,
      );
    }

    // Leaves.
    _leaf(canvas, w * 0.39, h * 0.61, 0.7);
    _leaf(canvas, w * 0.62, h * 0.63, -0.7);
    _leaf(canvas, w * 0.44, h * 0.70, 0.5);
    _leaf(canvas, w * 0.57, h * 0.71, -0.5);

    // Bouquet wrapping.
    final wrap = Path()
      ..moveTo(w * 0.24, h * 0.55)
      ..quadraticBezierTo(
        w * 0.50,
        h * 0.63,
        w * 0.76,
        h * 0.55,
      )
      ..lineTo(w * 0.65, h * 0.91)
      ..quadraticBezierTo(
        w * 0.50,
        h * 0.97,
        w * 0.35,
        h * 0.91,
      )
      ..close();

    final wrapPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFE9E5),
          Color(0xFFE8C3BC),
          Color(0xFFF8DDD8),
        ],
      ).createShader(
        Rect.fromLTWH(
          w * 0.24,
          h * 0.55,
          w * 0.52,
          h * 0.42,
        ),
      );

    canvas.drawShadow(
      wrap,
      const Color(0xFF925365),
      12,
      false,
    );

    canvas.drawPath(wrap, wrapPaint);

    // Wrapping folds.
    final foldPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(w * 0.37, h * 0.61),
      Offset(w * 0.44, h * 0.88),
      foldPaint,
    );

    canvas.drawLine(
      Offset(w * 0.63, h * 0.61),
      Offset(w * 0.56, h * 0.88),
      foldPaint,
    );

    // Ribbon.
    final ribbonPaint = Paint()
      ..color = const Color(0xFFB47780)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(w * 0.50, h * 0.72),
      Offset(w * 0.50, h * 0.87),
      ribbonPaint,
    );

    // Ribbon bow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.45, h * 0.75),
        width: w * 0.09,
        height: h * 0.055,
      ),
      Paint()..color = const Color(0xFFB47780),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.55, h * 0.75),
        width: w * 0.09,
        height: h * 0.055,
      ),
      Paint()..color = const Color(0xFFB47780),
    );

    // Flowers.
    _flower(
      canvas,
      Offset(w * 0.50, h * 0.22),
      w * 0.105,
      const Color(0xFFD58C9A),
      const Color(0xFFFFE7E3),
    );

    _flower(
      canvas,
      Offset(w * 0.32, h * 0.34),
      w * 0.083,
      const Color(0xFFE8B2B6),
      const Color(0xFFFFE9E7),
    );

    _flower(
      canvas,
      Offset(w * 0.68, h * 0.34),
      w * 0.09,
      const Color(0xFFC9788A),
      const Color(0xFFF9D9DC),
    );

    _flower(
      canvas,
      Offset(w * 0.40, h * 0.47),
      w * 0.072,
      const Color(0xFFF0C3C2),
      const Color(0xFFFFF0E6),
    );

    _flower(
      canvas,
      Offset(w * 0.60, h * 0.47),
      w * 0.075,
      const Color(0xFFD99BA4),
      const Color(0xFFFFE9E5),
    );
  }

  void _flower(
    Canvas canvas,
    Offset center,
    double radius,
    Color petalColor,
    Color centerColor,
  ) {
    final petalPaint = Paint()..color = petalColor;

    for (int i = 0; i < 8; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi / 4);

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -radius * 0.48),
          width: radius * 0.68,
          height: radius * 1.08,
        ),
        petalPaint,
      );

      canvas.restore();
    }

    canvas.drawCircle(
      center,
      radius * 0.25,
      Paint()..color = centerColor,
    );

    canvas.drawCircle(
      center,
      radius * 0.10,
      Paint()..color = const Color(0xFFC6A17D),
    );
  }

  void _leaf(
    Canvas canvas,
    double x,
    double y,
    double angle,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);

    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-30, -28, -38, -5)
      ..quadraticBezierTo(-25, 15, 0, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFF91A184),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LuxuryBouquetPainter oldDelegate) {
    return false;
  }
}
