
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
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  static const String _adminEmail = 'fazlianan321@gmail.com';

  bool _isRegister = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _loading = false;

  String? _error;
  String? _success;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _fade = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, .045),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  String get _email => _emailController.text.trim().toLowerCase();

  bool _validEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(value.trim());
  }

  void _setMode({required bool register}) {
    setState(() {
      _isRegister = register;
      _error = null;
      _success = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
    });

    _formKey.currentState?.reset();
  }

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

      // Memuat ulang status verifikasi email dari Firebase.
      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        throw FirebaseAuthException(code: 'user-not-found');
      }

      // Akun yang belum diverifikasi tidak boleh masuk.
      if (!refreshedUser.emailVerified) {
        await refreshedUser.sendEmailVerification();
        await _auth.signOut();

        throw FirebaseAuthException(
          code: 'email-not-verified',
        );
      }
      await refreshedUser.getIdToken(true);

      final signedInEmail =
          (refreshedUser.email ?? _email).trim().toLowerCase();

      // Mengambil role akun dari Cloud Firestore.
      final profile = await _db
          .collection('users')
          .doc(refreshedUser.uid)
          .get();

      final data = profile.data() ?? <String, dynamic>{};
      final role = (data['role'] ?? '').toString().toLowerCase();

      // Login administrator.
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

      // Email administrator tidak boleh digunakan sebagai pelanggan.
      if (signedInEmail == _adminEmail) {
        await _auth.signOut();

        throw FirebaseAuthException(
          code: 'admin-role-not-configured',
        );
      }

      // Akun pelanggan harus memiliki role customer.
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
      } catch (_) {
        // Tidak perlu melakukan apa pun jika sign out gagal.
      }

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

  Future<void> _register() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    // Email khusus administrator tidak boleh didaftarkan secara publik.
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

      // Membuat profil pelanggan di Firestore.
      await _db.collection('users').doc(createdUser.uid).set({
        'uid': createdUser.uid,
        'name': name,
        'email': _email,
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Mengirim email verifikasi.
      await createdUser.sendEmailVerification();

      // Keluar setelah pendaftaran agar pengguna harus verifikasi dahulu.
      await _auth.signOut();

      if (!mounted) return;

      setState(() {
        _isRegister = false;
        _passwordController.clear();
        _confirmPasswordController.clear();

        _success =
            'Akun berhasil dibuat. Tautan verifikasi telah dikirim '
            'ke email kamu. Silakan verifikasi terlebih dahulu '
            'sebelum masuk.';
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _authMessage(e);
      });
    } catch (_) {
      try {
        await _auth.signOut();
      } catch (_) {
        // Tidak perlu melakukan apa pun jika sign out gagal.
      }

      if (!mounted) return;

      setState(() {
        _error = createdUser == null
            ? 'Registrasi belum berhasil. Silakan coba kembali.'
            : 'Akun sudah dibuat, tetapi proses verifikasi belum '
                'berhasil dikirim. Coba masuk kembali untuk '
                'mengirim ulang email verifikasi.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _resetPassword() async {
    if (_loading) return;

    final email = _email;

    if (!_validEmail(email)) {
      setState(() {
        _error = 'Masukkan email yang valid terlebih dahulu untuk '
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
            'Jika email terdaftar, tautan reset password akan dikirim.';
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
        return 'Email kamu belum diverifikasi. Kami telah mengirim '
            'ulang tautan verifikasi. Periksa Gmail, termasuk folder Spam.';

      case 'admin-access-denied':
        return 'Akun ini tidak memiliki izin administrator.';

      case 'admin-role-not-configured':
        return 'Akun administrator belum diaktifkan dengan benar. '
            'Periksa konfigurasi akun Admin di Firebase.';

      case 'invalid-user-role':
        return 'Role akun tidak valid. Hubungi administrator.';

      case 'operation-not-allowed':
        return 'Metode Email/Password belum diaktifkan di Firebase.';

      default:
        return e.message ?? 'Autentikasi gagal. Silakan coba kembali.';
    }
  }

  
void _goBack() {
  FocusScope.of(context).unfocus();

  // Jika sedang di halaman Register,
  // kembali ke mode Login, bukan keluar dari LoginScreen.
  if (_isRegister) {
    _setMode(register: false);
    return;
  }

  // Jika sedang di Login, jalankan navigasi kembali.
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


  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned(
            top: -115,
            right: -100,
            child: _SoftCircle(
              size: 280,
              color: Color(0x25D96C91),
            ),
          ),
          const Positioned(
            bottom: -130,
            left: -110,
            child: _SoftCircle(
              size: 310,
              color: Color(0x20B88772),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Tombol kembali berada di luar area scroll.
                SizedBox(
                  height: 62,
                  width: double.infinity,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 18),
                      child: Material(
                        color: Colors.white.withValues(alpha: .92),
                        shape: const CircleBorder(),
                        elevation: 1,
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
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      width < 420 ? 18 : 28,
                      8,
                      width < 420 ? 18 : 28,
                      30,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 1060,
                        ),
                        child: FadeTransition(
                          opacity: _fade,
                          child: SlideTransition(
                            position: _slide,
                            child: wide
                                ? _wideLayout()
                                : _compactLayout(),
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

  Widget _compactLayout() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: _formCard(),
      ),
    );
  }

  Widget _wideLayout() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: .07),
            blurRadius: 48,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: IntrinsicHeight(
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
                  horizontal: 42,
                  vertical: 42,
                ),
                child: _formContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _brandPanel() {
    return Container(
      constraints: const BoxConstraints(minHeight: 610),
      padding: const EdgeInsets.all(42),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF4DDE5),
            Color(0xFFFFF8F2),
            Color(0xFFF1E1D8),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .82),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.pinkDark.withValues(alpha: .10),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.local_florist_rounded,
              color: AppColors.pinkDark,
              size: 58,
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'F L O   B U C K E T',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.pinkDark,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.4,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Every Flower\nTells a Story.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 38,
              height: 1.18,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.3,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Temukan rangkaian bunga istimewa untuk '
            'mengabadikan setiap momen berharga.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text.withValues(alpha: .72),
              fontSize: 13,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 34),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 26,
            runSpacing: 18,
            children: [
              _BrandFeature(
                icon: Icons.spa_outlined,
                label: 'Fresh Flowers',
              ),
              _BrandFeature(
                icon: Icons.favorite_border_rounded,
                label: 'Made with Love',
              ),
            ],
          ),
          const SizedBox(height: 42),
          Text(
            'A little beauty, delivered with love.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.roseGold.withValues(alpha: .95),
              fontSize: 11,
              fontStyle: FontStyle.italic,
              letterSpacing: .4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard() {
    return Container(
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 380 ? 20 : 28,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: .055),
            blurRadius: 36,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: _formContent(),
    );
  }

  Widget _formContent() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (MediaQuery.sizeOf(context).width < 900) ...[
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.pinkLight,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.local_florist_rounded,
                  color: AppColors.pinkDark,
                  size: 37,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'FLO BUCKET',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.pinkDark,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 22),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(.025, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Text(
              _isRegister
                  ? 'Create an account'
                  : 'Welcome back!',
              key: ValueKey('heading-$_isRegister'),
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 27,
                fontWeight: FontWeight.w700,
                letterSpacing: -.8,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isRegister
                ? 'Buat akun untuk menikmati pengalaman Flo Bucket.'
                : 'Masuk dan temukan bunga favoritmu.',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 23),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeInOut,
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
                  const SizedBox(height: 16),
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
                const SizedBox(height: 16),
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
                  const SizedBox(height: 16),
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
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _loading
                  ? null
                  : (_isRegister ? _register : _login),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.pinkDark,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    AppColors.pinkDark.withValues(alpha: .6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 0,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: _loading
                    ? const SizedBox(
                        key: ValueKey('loading'),
                        width: 21,
                        height: 21,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        key: ValueKey('action-$_isRegister'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isRegister ? 'Buat Akun' : 'Masuk',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Icon(
                            _isRegister
                                ? Icons.person_add_alt_1_rounded
                                : Icons.arrow_forward_rounded,
                            size: 17,
                          ),
                        ],
                      ),
              ),
            ),
          ),
          if (!_isRegister) ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading ? null : _resetPassword,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.pinkDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 10,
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
          const SizedBox(height: 8),
          Wrap(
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
          ),
          const SizedBox(height: 10),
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
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: AppColors.textLight,
          fontSize: 12,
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
          vertical: 16,
        ),
        errorMaxLines: 2,
        errorStyle: const TextStyle(fontSize: 10),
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

  Widget _message() {
    if (_error == null && _success == null) {
      return const SizedBox.shrink();
    }

    final isError = _error != null;
    final color = isError ? AppColors.error : AppColors.green;

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: .2),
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
              size: 18,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                _error ?? _success!,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
        Icon(
          icon,
          color: AppColors.pinkDark,
          size: 23,
        ),
        const SizedBox(height: 8),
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
