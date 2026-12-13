
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../theme/app_theme.dart';

import 'home_screen.dart';
import 'explore_screen.dart';
import 'cart_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';
import 'admin_dashboard_screen.dart';

class MainNavigation extends StatefulWidget {
  final bool startWithLogin;

  const MainNavigation({
    super.key,
    this.startWithLogin = false,
  });

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with SingleTickerProviderStateMixin {
  // ============================================================
  // COMMIT 1 — NAVIGATION STATE
  // ============================================================

  int selectedIndex = 0;

  bool isLoggedIn = false;
  bool isAdmin = false;
  bool isOpeningLogin = false;

  // Mencegah Home tampil sebelum Login dibuka dari Welcome Screen.
  bool _initialLoginPending = false;

  String customerName = '';
  String customerEmail = '';

  // ============================================================
  // COMMIT 2 — PAGE ANIMATION
  // ============================================================

  late final AnimationController _pageController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _slideAnimation;

  StreamSubscription<User?>? _authSubscription;

  // ============================================================
  // COMMIT 3 — PAGE LIST
  // ============================================================

  List<Widget> get _pages => [
        HomeScreen(
  isLoggedIn: isLoggedIn,
  onRequireLogin: () => _openLogin(targetIndex: 0),

  // Navigasi tombol Explore Our Collection
  onExploreTap: () => _changePage(1),
),

        ExploreScreen(
          isLoggedIn: isLoggedIn,
          onRequireLogin: () => _openLogin(targetIndex: 1),
        ),

        CartScreen(
          onExplore: () => _changePage(1),
        ),

        const OrdersScreen(),

        ProfileScreen(
          isLoggedIn: isLoggedIn && !isAdmin,
          customerName: customerName,
          customerEmail: customerEmail,
          onLoginTap: () => _openLogin(targetIndex: 4),
          onLogout: _logoutCustomer,
        ),
      ];

  // ============================================================
  // COMMIT 4 — INITIALIZATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _initialLoginPending = widget.startWithLogin;

    _pageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _pageController,
      curve: Curves.easeOutCubic,
    );

    _slideAnimation = Tween<double>(
      begin: 18,
      end: 0,
    ).animate(
      CurvedAnimation(
        parent: _pageController,
        curve: Curves.easeOutCubic,
      ),
    );

    _pageController.value = 1;

    _listenToAuthChanges();

    // Login langsung dibuka tanpa menampilkan Home terlebih dahulu.
    if (widget.startWithLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        setState(() {
          _initialLoginPending = false;
        });

        _openLogin(targetIndex: 0);
      });
    }
  }

  // ============================================================
  // COMMIT 5 — FIREBASE AUTH LISTENER
  // ============================================================

  void _listenToAuthChanges() {
    _authSubscription =
        FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted) return;

      if (user == null) {
        setState(() {
          isLoggedIn = false;
          customerName = '';
          customerEmail = '';
        });
      } else {
        setState(() {
          isLoggedIn = true;

          customerName =
              user.displayName?.trim().isNotEmpty == true
                  ? user.displayName!.trim()
                  : customerName;

          customerEmail = user.email ?? '';
        });
      }
    });
  }

  // ============================================================
  // COMMIT 6 — DISPOSE
  // ============================================================

  @override
  void dispose() {
    _authSubscription?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  // ============================================================
  // COMMIT 7 — PAGE NAVIGATION
  // ============================================================

  void _changePage(int index) {
    if (!mounted || selectedIndex == index) return;

    setState(() {
      selectedIndex = index;
    });

    _pageController.forward(from: 0);
  }

  bool _requiresLogin(int index) {
    return index == 2 || index == 3 || index == 4;
  }

  void _onDestinationSelected(int index) {
    if (isOpeningLogin) return;

    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (_requiresLogin(index) &&
        !isLoggedIn &&
        firebaseUser == null) {
      _openLogin(targetIndex: index);
      return;
    }

    if (firebaseUser != null && !isLoggedIn) {
      setState(() {
        isLoggedIn = true;
        customerName =
            firebaseUser.displayName ?? customerName;
        customerEmail = firebaseUser.email ?? '';
      });
    }

    _changePage(index);
  }

  // ============================================================
  // COMMIT 8 — PREMIUM LOGIN TRANSITION
  // ============================================================

  Future<void> _openLogin({
    required int targetIndex,
  }) async {
    if (!mounted || isOpeningLogin) return;

    final currentUser = FirebaseAuth.instance.currentUser;

    // Jika sesi Firebase masih aktif, langsung buka halaman tujuan.
    if (currentUser != null) {
      setState(() {
        isLoggedIn = true;
        customerName =
            currentUser.displayName ?? customerName;
        customerEmail = currentUser.email ?? '';
      });

      _changePage(targetIndex);
      return;
    }

    setState(() {
      isOpeningLogin = true;
    });

    try {
      await Navigator.of(context).push(
        PageRouteBuilder(
          settings: const RouteSettings(name: '/login'),
          transitionDuration: const Duration(milliseconds: 280),
          reverseTransitionDuration:
              const Duration(milliseconds: 220),

          pageBuilder: (context, animation, secondaryAnimation) {
            return LoginScreen(
              onCustomerLogin: (session) {
                if (!mounted) return;

                setState(() {
                  customerName = session.name;
                  customerEmail = session.email;
                  isLoggedIn = true;
                  isAdmin = false;
                });
              },

              onLogin: (admin) {
                if (!mounted) return;

                Navigator.of(context).pop();

                if (admin) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _openAdminDashboard();
                    }
                  });
                } else {
                  final user = FirebaseAuth.instance.currentUser;

                  setState(() {
                    isLoggedIn = true;
                    isAdmin = false;

                    customerName =
                        user?.displayName ?? customerName;

                    customerEmail =
                        user?.email ?? customerEmail;
                  });

                  _changePage(targetIndex);
                }
              },
            );
          },

          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            return FadeTransition(
              opacity: curvedAnimation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.035, 0),
                  end: Offset.zero,
                ).animate(curvedAnimation),
                child: child,
              ),
            );
          },
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isOpeningLogin = false;
        });
      }
    }
  }

  // ============================================================
  // COMMIT 9 — ADMIN DASHBOARD
  // ============================================================

  void _openAdminDashboard() {
    if (!mounted) return;

    setState(() {
      isLoggedIn = true;
      isAdmin = true;
    });

    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, animation, secondaryAnimation) {
          return AdminDashboardScreen(
            onLogout: _logoutAdmin,
          );
        },
        transitionsBuilder:
            (_, animation, secondaryAnimation, child) {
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
              child: child,
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // COMMIT 10 — ADMIN LOGOUT
  // ============================================================

  Future<void> _logoutAdmin() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).pop();

      setState(() {
        isLoggedIn = false;
        isAdmin = false;
        selectedIndex = 0;
        customerName = '';
        customerEmail = '';
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openLogin(targetIndex: 0);
        }
      });
    } catch (e) {
      debugPrint('Admin logout error: $e');
    }
  }

  // ============================================================
  // COMMIT 11 — CUSTOMER LOGOUT
  // ============================================================

  Future<void> _logoutCustomer() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      setState(() {
        isLoggedIn = false;
        isAdmin = false;
        customerName = '';
        customerEmail = '';
      });

      _changePage(0);
    } catch (e) {
      debugPrint('Customer logout error: $e');
    }
  }

  // ============================================================
  // COMMIT 12 — INITIAL LOGIN SCREEN
  // ============================================================

  Widget _buildInitialLoginSurface() {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: SizedBox.expand(),
    );
  }

  // ============================================================
  // COMMIT 13 — MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    // Jangan tampilkan Home maupun Navigation Bar
    // ketika Login sedang disiapkan dari Welcome Screen.
    if (_initialLoginPending) {
      return _buildInitialLoginSurface();
    }

    return Scaffold(
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: AnimatedBuilder(
          animation: _pageController,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.translate(
                offset: Offset(
                  0,
                  _slideAnimation.value,
                ),
                child: IndexedStack(
                  index: selectedIndex,
                  children: _pages,
                ),
              ),
            );
          },
        ),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.pinkLight,
        elevation: 0,
        height: 68,
        labelBehavior:
            NavigationDestinationLabelBehavior.alwaysShow,

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag_rounded),
            label: 'Cart',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
