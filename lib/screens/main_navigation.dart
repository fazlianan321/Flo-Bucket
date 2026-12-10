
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
  int selectedIndex = 0;

  bool isLoggedIn = false;
  bool isAdmin = false;
  bool isOpeningLogin = false;

  String customerName = '';
  String customerEmail = '';

  // Controller animasi perpindahan halaman.
  late final AnimationController _pageController;

  late final Animation<double> _fadeAnimation;

  late final Animation<double> _slideAnimation;

  List<Widget> get _pages => [
        HomeScreen(
          isLoggedIn: isLoggedIn,
          onRequireLogin: () => _openLogin(targetIndex: 0),
        ),
        ExploreScreen(
          isLoggedIn: isLoggedIn,
          onRequireLogin: () => _openLogin(targetIndex: 1),
        ),
         CartScreen(
  onExplore: () => _changePage(1),
),
        const OrdersScreen(),
        const ProfileScreen(),
      ];

  @override
  void initState() {
    super.initState();

    _pageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _pageController,
      curve: Curves.easeOutCubic,
    );

    _slideAnimation = Tween<double>(
      begin: 22,
      end: 0,
    ).animate(
      CurvedAnimation(
        parent: _pageController,
        curve: Curves.easeOutCubic,
      ),
    );

    // Animasi pertama langsung tampil normal.
    _pageController.value = 1;

    if (widget.startWithLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openLogin(targetIndex: 0);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Menjalankan animasi ketika berpindah tab.
  void _changePage(int index) {
    if (selectedIndex == index) return;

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

    if (_requiresLogin(index) && !isLoggedIn) {
      _openLogin(targetIndex: index);
      return;
    }

    _changePage(index);
  }

  Future<void> _openLogin({
    required int targetIndex,
  }) async {
    if (isOpeningLogin || isLoggedIn) return;

    setState(() {
      isOpeningLogin = true;
    });

    try {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            onCustomerLogin: (session) {
              if (!mounted) return;

              setState(() {
                customerName = session.name;
                customerEmail = session.email;
              });
            },
            onLogin: (admin) {
              if (!mounted) return;

              Navigator.of(context).pop();

              if (admin) {
                _openAdminDashboard();
              } else {
                setState(() {
                  isLoggedIn = true;
                  isAdmin = false;
                });

                _changePage(targetIndex);
              }
            },
          ),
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

  void _openAdminDashboard() {
    if (!mounted) return;

    setState(() {
      isLoggedIn = true;
      isAdmin = true;
    });

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminDashboardScreen(
          onLogout: _logoutAdmin,
        ),
      ),
    );
  }

  // LOGOUT ADMIN
  Future<void> _logoutAdmin() async {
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
  }

  // LOGOUT CUSTOMER
  Future<void> _logoutCustomer() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    setState(() {
      isLoggedIn = false;
      isAdmin = false;
      customerName = '';
      customerEmail = '';
    });

    _changePage(0);
  }

  @override
  Widget build(BuildContext context) {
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
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,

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
