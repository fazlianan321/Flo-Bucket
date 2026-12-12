import 'dart:math' as math;
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class CustomerSession {
  final String name;
  final String email;

  const CustomerSession({
    required this.name,
    required this.email,
  });
}

class LoginScreen extends StatefulWidget {
  final ValueChanged<bool> onLogin;
  final ValueChanged<CustomerSession>? onCustomerLogin;

  const LoginScreen({
    super.key,
    required this.onLogin,
    this.onCustomerLogin,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AnimationController _entranceController;
  late final AnimationController _floatingController;
  late final AnimationController _ambientController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _scaleAnimation;

  static const String _adminEmail = 'fazlianan321@gmail.com';

  bool _isRegister = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _loading = false;

  String? _error;
  String? _success;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  String get _email => _emailController.text.trim().toLowerCase();

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );

    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat(reverse: true);

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 9000),
    )..repeat();

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.05, 1, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, .055),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(
          0.05,
          1,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _scaleAnimation = Tween<double>(
      begin: .96,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(
          .1,
          1,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _entranceController.dispose();
    _floatingController.dispose();
    _ambientController.dispose();

    super.dispose();
  }

  // ============================================================
  // ANIMATION HELPERS
  // ============================================================

  Widget _staggered({
    required Widget child,
    required double start,
    required double end,
    Offset offset = const Offset(0, 18),
    double beginScale = .97,
  }) {
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final value = animation.value;

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: offset * (1 - value),
            child: Transform.scale(
              scale: beginScale + ((1 - beginScale) * value),
              child: child,
            ),
          ),
        );
      },
    );
  }

  Widget _ambientCircle({
    required double size,
    required Color color,
    required double phase,
    required double movement,
  }) {
    return AnimatedBuilder(
      animation: _ambientController,
      builder: (context, child) {
        final wave = math.sin(
          (_ambientController.value * math.pi * 2) + phase,
        );

        return Transform.translate(
          offset: Offset(
            wave * movement,
            math.cos(
                  (_ambientController.value * math.pi * 2) + phase,
                ) *
                movement,
          ),
          child: Transform.scale(
            scale: 1 + (wave * .025),
            child: child,
          ),
        );
      },
      child: _SoftCircle(
        size: size,
        color: color,
      ),
    );
  }

  // ============================================================
  // VALIDATION
  // ============================================================

  bool _validEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(value.trim());
  }

  void _setMode({required bool register}) {
    if (_loading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isRegister = register;
      _error = null;
      _success = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
      _hidePassword = true;
      _hideConfirmPassword = true;
    });

    _formKey.currentState?.reset();
  }

  // ============================================================
  // FIREBASE LOGIN
  // ============================================================

  Future<void> _login() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: _email,
        password: _passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        throw FirebaseAuthException(code: 'user-not-found');
      }

      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        throw FirebaseAuthException(code: 'user-not-found');
      }

      if (!refreshedUser.emailVerified) {
        try {
          await refreshedUser.sendEmailVerification();
        } catch (_) {}

        await _auth.signOut();

        throw FirebaseAuthException(
          code: 'email-not-verified',
        );
      }

      await refreshedUser.getIdToken(true);

      final signedInEmail =
          (refreshedUser.email ?? _email).trim().toLowerCase();

      final profile = await _db
          .collection('users')
          .doc(refreshedUser.uid)
          .get();

      final data = profile.data() ?? <String, dynamic>{};
      final role = (data['role'] ?? '').toString().toLowerCase();

      if (role == 'admin') {
        if (signedInEmail != _adminEmail) {
          await _auth.signOut();

          throw FirebaseAuthException(
            code: 'admin-access-denied',
          );
        }

        widget.onLogin(true);
        return;
      }

      if (signedInEmail == _adminEmail) {
        await _auth.signOut();

        throw FirebaseAuthException(
          code: 'admin-role-not-configured',
        );
      }

      if (role != 'customer') {
        await _auth.signOut();

        throw FirebaseAuthException(
          code: 'invalid-user-role',
        );
      }

      final name = (data['name'] ??
              refreshedUser.displayName ??
              refreshedUser.email?.split('@').first ??
              'Flower Lover')
          .toString();

      widget.onCustomerLogin?.call(
        CustomerSession(
          name: name,
          email: refreshedUser.email ?? _email,
        ),
      );

      widget.onLogin(false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _authMessage(e);
      });
    } catch (_) {
      try {
        await _auth.signOut();
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        _error =
            'Terjadi kendala saat masuk. Periksa koneksi dan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ============================================================
  // FIREBASE REGISTER
  // ============================================================

  Future<void> _register() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (_email == _adminEmail) {
      setState(() {
        _error = 'Email ini merupakan akun administrator khusus.';
        _success = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });

    User? createdUser;
    bool profileCreated = false;

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: _email,
        password: _passwordController.text,
      );

      createdUser = credential.user;

      if (createdUser == null) {
        throw FirebaseAuthException(
          code: 'operation-not-allowed',
        );
      }

      final name = _nameController.text.trim();

      await createdUser.updateDisplayName(name);

      await _db.collection('users').doc(createdUser.uid).set({
        'uid': createdUser.uid,
        'name': name,
        'email': _email,
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      profileCreated = true;

      await createdUser.sendEmailVerification();
      await _auth.signOut();

      if (!mounted) return;

      setState(() {
        _isRegister = false;
        _passwordController.clear();
        _confirmPasswordController.clear();
        _error = null;

        _success =
            'Akun berhasil dibuat! Tautan verifikasi telah dikirim '
            'ke email kamu. Silakan periksa Gmail, termasuk folder Spam, '
            'dan verifikasi sebelum masuk.';
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _authMessage(e);
      });
    } catch (_) {
      try {
        await _auth.signOut();
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        if (createdUser != null && profileCreated) {
          _isRegister = false;
          _error =
              'Profil akun berhasil dibuat, tetapi email verifikasi '
              'belum berhasil dikirim. Coba masuk kembali untuk '
              'mengirim ulang tautan verifikasi.';
        } else {
          _error =
              'Registrasi belum berhasil diselesaikan. '
              'Silakan coba kembali.';
        }
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ============================================================
  // RESET PASSWORD
  // ============================================================

  Future<void> _resetPassword() async {
    if (_loading) return;

    final email = _email;

    if (!_validEmail(email)) {
      setState(() {
        _error =
            'Masukkan email yang valid terlebih dahulu untuk '
            'menerima tautan reset password.';
        _success = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });

    try {
      await _auth.sendPasswordResetEmail(email: email);

      if (!mounted) return;

      setState(() {
        _success =
            'Jika email terdaftar, tautan reset password akan dikirim. '
            'Silakan periksa kotak masuk email kamu.';
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _authMessage(e);
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Gagal mengirim email reset. Coba lagi nanti.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ============================================================
  // AUTH ERROR MESSAGES
  // ============================================================

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';

      case 'user-not-found':
      case 'invalid-credential':
      case 'wrong-password':
        return 'Email atau password tidak sesuai.';

      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';

      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';

      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba beberapa saat lagi.';

      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringanmu.';

      case 'email-not-verified':
        return 'Email kamu belum diverifikasi. Kami telah mencoba '
            'mengirim ulang tautan verifikasi. Periksa Gmail dan folder Spam.';

      case 'admin-access-denied':
        return 'Akun ini tidak memiliki izin administrator.';

      case 'admin-role-not-configured':
        return 'Akun administrator belum dikonfigurasi dengan benar. '
            'Periksa role akun Admin di Firebase.';

      case 'invalid-user-role':
        return 'Role akun tidak valid. Hubungi administrator.';

      case 'operation-not-allowed':
        return 'Metode Email/Password belum diaktifkan di Firebase.';

      default:
        return e.message ?? 'Autentikasi gagal. Silakan coba kembali.';
    }
  }

  // ============================================================
  // BACK NAVIGATION
  // ============================================================

  void _goBack() {
    FocusScope.of(context).unfocus();

    if (_loading) return;

    if (_isRegister) {
      _setMode(register: false);
      return;
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada halaman sebelumnya.'),
        ),
      );
    }
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -130,
            right: -100,
            child: _ambientCircle(
              size: 300,
              color: const Color(0x24D96C91),
              phase: 0,
              movement: 12,
            ),
          ),
          Positioned(
            bottom: -140,
            left: -110,
            child: _ambientCircle(
              size: 330,
              color: const Color(0x20B88772),
              phase: 2,
              movement: 15,
            ),
          ),
          Positioned(
            top: 190,
            left: -85,
            child: _ambientCircle(
              size: 150,
              color: AppColors.pinkLight.withValues(alpha: .24),
              phase: 4,
              movement: 8,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _staggered(
                  start: 0,
                  end: .38,
                  offset: const Offset(-12, 0),
                  child: _topBar(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      width < 420 ? 18 : 28,
                      10,
                      width < 420 ? 18 : 28,
                      35,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 1080,
                        ),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: ScaleTransition(
                              scale: _scaleAnimation,
                              child: wide
                                  ? _wideLayout()
                                  : _compactLayout(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TOP NAVIGATION
  // ============================================================

  Widget _topBar() {
    return SizedBox(
      height: 66,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            _AnimatedHover(
              child: Material(
                color: Colors.white.withValues(alpha: .94),
                shape: const CircleBorder(),
                elevation: 2,
                shadowColor: AppColors.pinkDark.withValues(alpha: .08),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _goBack,
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.text,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            const Text(
              'F L O   B U C K E T',
              style: TextStyle(
                color: AppColors.pinkDark,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // RESPONSIVE LAYOUT
  // ============================================================

  Widget _compactLayout() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 490),
        child: _staggered(
          start: .08,
          end: .72,
          offset: const Offset(0, 24),
          beginScale: .985,
          child: _formCard(),
        ),
      ),
    );
  }

  Widget _wideLayout() {
    return _staggered(
      start: .08,
      end: .78,
      offset: const Offset(0, 22),
      beginScale: .975,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: AppColors.divider.withValues(alpha: .8),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.text.withValues(alpha: .075),
              blurRadius: 55,
              offset: const Offset(0, 22),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: _brandPanel(),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 45,
                  vertical: 48,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _formContent(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BRAND PANEL
  // ============================================================

  Widget _brandPanel() {
    return Container(
      constraints: const BoxConstraints(minHeight: 650),
      padding: const EdgeInsets.all(42),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF3DCE5),
            Color(0xFFFFF8F2),
            Color(0xFFF0DED4),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _staggered(
            start: .08,
            end: .45,
            offset: const Offset(0, 25),
            beginScale: .82,
            child: AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                final offset = -7 * _floatingController.value;

                return Transform.translate(
                  offset: Offset(0, offset),
                  child: child,
                );
              },
              child: Container(
                width: 118,
                height: 118,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .88),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.pinkDark.withValues(alpha: .13),
                      blurRadius: 35,
                      offset: const Offset(0, 13),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.local_florist_rounded,
                  color: AppColors.pinkDark,
                  size: 62,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          _staggered(
            start: .22,
            end: .50,
            offset: const Offset(0, 12),
            child: const Text(
              'F L O   B U C K E T',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.pinkDark,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.8,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _staggered(
            start: .30,
            end: .62,
            offset: const Offset(0, 20),
            child: const Text(
              'Every Flower\nTells a Story.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 40,
                height: 1.16,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.5,
              ),
            ),
          ),
          const SizedBox(height: 20),
          _staggered(
            start: .42,
            end: .68,
            child: Text(
              'Temukan rangkaian bunga istimewa untuk '
              'mengabadikan setiap momen berharga.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text.withValues(alpha: .72),
                fontSize: 13,
                height: 1.9,
              ),
            ),
          ),
          const SizedBox(height: 38),
          _staggered(
            start: .52,
            end: .78,
            child: const Wrap(
              alignment: WrapAlignment.center,
              spacing: 34,
              runSpacing: 22,
              children: [
                _BrandFeature(
                  icon: Icons.spa_outlined,
                  label: 'Fresh Flowers',
                ),
                _BrandFeature(
                  icon: Icons.favorite_border_rounded,
                  label: 'Made with Love',
                ),
                _BrandFeature(
                  icon: Icons.card_giftcard_rounded,
                  label: 'Special Moments',
                ),
              ],
            ),
          ),
          const SizedBox(height: 48),
          _staggered(
            start: .66,
            end: .92,
            child: Column(
              children: [
                Container(
                  width: 55,
                  height: 1,
                  color: AppColors.roseGold.withValues(alpha: .55),
                ),
                const SizedBox(height: 18),
                Text(
                  'A little beauty, delivered with love.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.roseGold.withValues(alpha: .95),
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    letterSpacing: .5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMPACT FORM CARD
  // ============================================================

  Widget _formCard() {
    return Container(
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 380 ? 21 : 29,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(29),
        border: Border.all(
          color: AppColors.divider.withValues(alpha: .8),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: .065),
            blurRadius: 40,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: _formContent(),
    );
  }

  // ============================================================
  // FORM CONTENT
  // ============================================================

  Widget _formContent() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (MediaQuery.sizeOf(context).width < 900) ...[
            Center(
              child: AnimatedBuilder(
                animation: _floatingController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(
                      0,
                      -4 * _floatingController.value,
                    ),
                    child: child,
                  );
                },
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFF8E4EB),
                        Color(0xFFF0D5DF),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.pinkDark.withValues(alpha: .10),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.local_florist_rounded,
                    color: AppColors.pinkDark,
                    size: 42,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 17),
            _staggered(
              start: .20,
              end: .48,
              child: const Text(
                'F L O   B U C K E T',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.pinkDark,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.7,
                ),
              ),
            ),
            const SizedBox(height: 27),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(.035, .02),
                    end: Offset.zero,
                  ).animate(animation),
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: .97,
                      end: 1,
                    ).animate(animation),
                    child: child,
                  ),
                ),
              );
            },
            child: Column(
              key: ValueKey('form-heading-$_isRegister'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isRegister
                      ? 'Create an account'
                      : 'Welcome back!',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  _isRegister
                      ? 'Buat akun untuk menikmati pengalaman Flo Bucket.'
                      : 'Masuk dan temukan bunga favoritmu.',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          AnimatedSize(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isRegister) ...[
                  _label('Nama lengkap'),
                  const SizedBox(height: 8),
                  _input(
                    controller: _nameController,
                    hint: 'Nama lengkap kamu',
                    icon: Icons.person_outline_rounded,
                    action: TextInputAction.next,
                    validator: (value) {
                      if (value == null || value.trim().length < 2) {
                        return 'Nama minimal 2 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 17),
                ],
                _label('Email'),
                const SizedBox(height: 8),
                _input(
                  controller: _emailController,
                  hint: 'nama@email.com',
                  icon: Icons.mail_outline_rounded,
                  type: TextInputType.emailAddress,
                  action: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email wajib diisi.';
                    }

                    if (!_validEmail(value)) {
                      return 'Masukkan alamat email yang valid.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 17),
                _label('Password'),
                const SizedBox(height: 8),
                _input(
                  controller: _passwordController,
                  hint: 'Minimal 6 karakter',
                  icon: Icons.lock_outline_rounded,
                  obscure: _hidePassword,
                  action: _isRegister
                      ? TextInputAction.next
                      : TextInputAction.done,
                  submitted: _isRegister ? null : (_) => _login(),
                  suffix: IconButton(
                    tooltip: _hidePassword
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    onPressed: () {
                      setState(() {
                        _hidePassword = !_hidePassword;
                      });
                    },
                    icon: Icon(
                      _hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.muted,
                      size: 20,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password wajib diisi.';
                    }

                    if (value.length < 6) {
                      return 'Password minimal 6 karakter.';
                    }

                    return null;
                  },
                ),
                if (_isRegister) ...[
                  const SizedBox(height: 17),
                  _label('Konfirmasi password'),
                  const SizedBox(height: 8),
                  _input(
                    controller: _confirmPasswordController,
                    hint: 'Ulangi password',
                    icon: Icons.lock_reset_rounded,
                    obscure: _hideConfirmPassword,
                    action: TextInputAction.done,
                    submitted: (_) => _register(),
                    suffix: IconButton(
                      tooltip: _hideConfirmPassword
                          ? 'Tampilkan password'
                          : 'Sembunyikan password',
                      onPressed: () {
                        setState(() {
                          _hideConfirmPassword =
                              !_hideConfirmPassword;
                        });
                      },
                      icon: Icon(
                        _hideConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.muted,
                        size: 20,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Konfirmasi password wajib diisi.';
                      }

                      if (value != _passwordController.text) {
                        return 'Password tidak sama.';
                      }

                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
          _message(),
          const SizedBox(height: 21),
          _primaryButton(),
          if (!_isRegister) ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading ? null : _resetPassword,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.pinkDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 11,
                  ),
                ),
                child: const Text(
                  'Lupa password?',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 9),
          _modeSwitcher(),
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: _goBack,
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 15,
              ),
              label: const Text('Kembali ke halaman utama'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.muted,
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PRIMARY BUTTON
  // ============================================================

  Widget _primaryButton() {
    return _AnimatedHover(
      child: SizedBox(
        height: 54,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.pinkDark.withValues(alpha: .20),
                blurRadius: 17,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: FilledButton(
            onPressed: _loading
                ? null
                : (_isRegister ? _register : _login),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.pinkDark,
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  AppColors.pinkDark.withValues(alpha: .55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: _loading
                  ? const SizedBox(
                      key: ValueKey('button-loading'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      key: ValueKey('button-$_isRegister'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isRegister ? 'Buat Akun' : 'Masuk',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .2,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(
                          _isRegister
                              ? Icons.person_add_alt_1_rounded
                              : Icons.arrow_forward_rounded,
                          size: 18,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LOGIN / REGISTER SWITCHER
  // ============================================================

  Widget _modeSwitcher() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          _isRegister
              ? 'Sudah punya akun? '
              : 'Belum punya akun? ',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
          ),
        ),
        TextButton(
          onPressed: _loading
              ? null
              : () => _setMode(register: !_isRegister),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.pinkDark,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            _isRegister ? 'Masuk sekarang' : 'Daftar sekarang',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // FORM FIELD HELPERS
  // ============================================================

  Widget _label(String value) {
    return Text(
      value,
      style: const TextStyle(
        color: AppColors.text,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? type,
    TextInputAction? action,
    bool obscure = false,
    Widget? suffix,
    ValueChanged<String>? submitted,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: type,
      textInputAction: action,
      obscureText: obscure,
      validator: validator,
      onFieldSubmitted: submitted,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: const TextStyle(
        color: AppColors.text,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: AppColors.textLight,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(
          icon,
          color: AppColors.pink,
          size: 20,
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        errorMaxLines: 2,
        errorStyle: const TextStyle(
          fontSize: 10,
          height: 1.3,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: AppColors.divider,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: AppColors.pink,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: AppColors.error,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1.2,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // STATUS MESSAGE
  // ============================================================

  Widget _message() {
    if (_error == null && _success == null) {
      return const SizedBox.shrink();
    }

    final isError = _error != null;
    final color = isError ? AppColors.error : AppColors.green;

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 15),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .075),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: .20),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: color,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _error ?? _success!,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  height: 1.55,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// HOVER ANIMATION
// ================================================================

class _AnimatedHover extends StatefulWidget {
  final Widget child;

  const _AnimatedHover({
    required this.child,
  });

  @override
  State<_AnimatedHover> createState() => _AnimatedHoverState();
}

class _AnimatedHoverState extends State<_AnimatedHover> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.045 : 1,
        duration: const Duration(milliseconds: 230),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

// ================================================================
// BRAND FEATURE
// ================================================================

class _BrandFeature extends StatelessWidget {
  final IconData icon;
  final String label;

  const _BrandFeature({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .72),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: AppColors.pinkDark,
            size: 22,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ================================================================
// BACKGROUND DECORATION
// ================================================================

class _SoftCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _SoftCircle({
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}