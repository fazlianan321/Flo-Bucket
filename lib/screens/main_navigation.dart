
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

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  bool isLoggedIn = false;
  bool isAdmin = false;
  bool isOpeningLogin = false;

  String customerName = '';
  String customerEmail = '';

  final List<Widget> _pages = const [
    HomeScreen(),
    ExploreScreen(),
    CartScreen(),
    OrdersScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();

    if (widget.startWithLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openLogin(targetIndex: 0);
        }
      });
    }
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

    setState(() {
      selectedIndex = index;
    });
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

              // Tutup halaman login setelah autentikasi berhasil.
              Navigator.of(context).pop();

              if (admin) {
                _openAdminDashboard();
              } else {
                setState(() {
                  isLoggedIn = true;
                  isAdmin = false;
                  selectedIndex = targetIndex;
                });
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
    // Akhiri sesi Firebase terlebih dahulu.
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    // Kembali dari dashboard admin.
    Navigator.of(context).pop();

    setState(() {
      isLoggedIn = false;
      isAdmin = false;
      selectedIndex = 0;
      customerName = '';
      customerEmail = '';
    });

    // Langsung tampilkan halaman login kembali.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _openLogin(targetIndex: 0);
      }
    });
  }

  void _logoutCustomer() {
    if (!mounted) return;

    setState(() {
      isLoggedIn = false;
      isAdmin = false;
      selectedIndex = 0;
      customerName = '';
      customerEmail = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: _pages,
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
