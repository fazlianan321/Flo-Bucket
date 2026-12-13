
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'product_detail_popup.dart';
import '../data/flower_data.dart';
import '../models/flower_product.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/product_card.dart';
import 'custom_bouquet_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool isLoggedIn;
  final VoidCallback onRequireLogin;
  final VoidCallback? onExploreTap;

  const HomeScreen({
    super.key,
    required this.isLoggedIn,
    required this.onRequireLogin,
    this.onExploreTap,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
  // ============================================================
  // COMMIT 1 — STATE & ANIMATION CONTROLLERS
  // ============================================================

  final TextEditingController searchController = TextEditingController();
  final ScrollController _homeScrollController = ScrollController();
  final PageController _reviewPageController = PageController(
    viewportFraction: 0.88,
  );

  String category = 'All';

  final Set<int> favorites = {};

  final List<String> categories = [
    'All',
    'Bouquets',
    'Fresh Flower',
    'Indoor Plant',
  ];

  late final AnimationController _introController;
  late final AnimationController _ambientController;
  late final AnimationController _aboutController;

  bool _bannerPressed = false;
  int _activeReview = 0;

  final List<_CustomerReview> _reviews = const [
    _CustomerReview(
      name: 'Nadia Putri',
      initials: 'NP',
      product: 'Soft Pink Tulip',
      rating: 5,
      comment:
          'Buketnya cantik banget! Warna bunganya sesuai ekspektasi dan packaging-nya juga elegan. Cocok sekali untuk hadiah.',
    ),
    _CustomerReview(
      name: 'Aulia Rahma',
      initials: 'AR',
      product: 'Custom Bouquet',
      rating: 5,
      comment:
          'Suka sekali dengan hasil custom bouquet-nya. Bisa menyesuaikan warna dan konsep sesuai keinginan.',
    ),
    _CustomerReview(
      name: 'Dinda Maharani',
      initials: 'DM',
      product: 'Royal Velvet Rose',
      rating: 5,
      comment:
          'Tampilannya sangat mewah dan bunganya terlihat indah. Detail rangkaiannya benar-benar diperhatikan.',
    ),
    _CustomerReview(
      name: 'Rizky Ananda',
      initials: 'RA',
      product: 'Pastel Daisy Charm',
      rating: 4,
      comment:
          'Pilihan bunganya menarik dan tampilannya minimalis. Sangat cocok untuk memberikan kejutan kepada orang tersayang.',
    ),
    _CustomerReview(
      name: 'Salsa Amelia',
      initials: 'SA',
      product: 'Blush Lily Elegance',
      rating: 5,
      comment:
          'Desain buketnya manis dan elegan. Pengalaman memilih bunga di Flo Bucket terasa menyenangkan.',
    ),
  ];

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6500),
    );

    _aboutController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    );

    _introController.forward();
    _ambientController.repeat(reverse: true);
    _aboutController.repeat(reverse: true);
  }

  @override
  void dispose() {
    searchController.dispose();
    _homeScrollController.dispose();
    _reviewPageController.dispose();
    _introController.dispose();
    _ambientController.dispose();
    _aboutController.dispose();

    super.dispose();
  }

  // ============================================================
  // COMMIT 2 — INTRO ANIMATION
  // ============================================================

  Widget _reveal({
    required Widget child,
    required double start,
    required double end,
    Offset offset = const Offset(0, 20),
    double scale = 0.96,
  }) {
    final animation = CurvedAnimation(
      parent: _introController,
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
              scale: scale + ((1 - scale) * value),
              child: child,
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // COMMIT 3 — SCROLL REVEAL
  // ============================================================

  Widget _sectionReveal({
    required Widget child,
    required int index,
  }) {
    return _ScrollReveal(
      controller: _homeScrollController,
      index: index,
      child: child,
    );
  }

  // ============================================================
  // COMMIT 4 — PRODUCT DETAIL POPUP
  // ============================================================

  void openDetail(FlowerProduct product) {
    showProductDetailPopup(
      context: context,
      product: product,
      onAddToCart: () {
        if (!widget.isLoggedIn) {
          Navigator.of(context).pop();
          widget.onRequireLogin();
          return;
        }

        addToCart(product);
      },
    );
  }

  // ============================================================
  // COMMIT 5 — CUSTOM BOUQUET NAVIGATION
  // ============================================================

  void openCustomBouquet() {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 550),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, animation, secondaryAnimation) {
          return const CustomBouquetScreen();
        },
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.07),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(
                  begin: 0.96,
                  end: 1,
                ).animate(curved),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // COMMIT 6 — CART & LOGIN VALIDATION
  // ============================================================

  void addToCart(FlowerProduct product) {
    if (!widget.isLoggedIn) {
      widget.onRequireLogin();
      return;
    }

    CartService.instance.addProduct(product);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${product.name} ditambahkan ke keranjang',
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.pinkDark,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  // ============================================================
  // COMMIT 7 — SEARCH
  // ============================================================

  void _onSearchChanged(String value) {
    setState(() {});
  }

  void _clearSearch() {
    searchController.clear();

    setState(() {
      category = 'All';
    });
  }

  // ============================================================
  // COMMIT 8 — PREMIUM HEADER
  // ============================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF1DCE3),
            Color(0xFFFFF8F6),
            Color(0xFFF5E7E9),
          ],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(38),
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -75,
            right: -55,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: -65,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                color: AppColors.pink.withOpacity(0.055),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 23,
            top: 155,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (context, child) {
                  final value = math.sin(
                    _ambientController.value * math.pi * 2,
                  );

                  return Transform.translate(
                    offset: Offset(0, value * 11),
                    child: Transform.rotate(
                      angle: value * 0.09,
                      child: child,
                    ),
                  );
                },
                child: Icon(
                  Icons.local_florist_rounded,
                  size: 125,
                  color: AppColors.pinkDark.withOpacity(0.065),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 29),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reveal(
                      start: 0,
                      end: 0.32,
                      offset: const Offset(-20, 0),
                      scale: 0.9,
                      child: Row(
                        children: [
                          Container(
                            width: 49,
                            height: 49,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(17),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.pinkDark.withOpacity(0.1),
                                  blurRadius: 20,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.local_florist_rounded,
                              color: AppColors.pinkDark,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'F L O   B U C K E T',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Flowers made with love',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.8),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.spa_outlined,
                              color: AppColors.roseGold,
                              size: 21,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 43),
                    _reveal(
                      start: 0.13,
                      end: 0.45,
                      offset: const Offset(-30, 12),
                      scale: 0.93,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth > 650;

                          return Text(
                            'A little beauty,',
                            style: TextStyle(
                              fontSize: wide ? 46 : 33,
                              height: 1.15,
                              fontWeight: FontWeight.w400,
                              fontStyle: FontStyle.italic,
                              color: AppColors.text,
                              letterSpacing: -1.2,
                            ),
                          );
                        },
                      ),
                    ),
                    _reveal(
                      start: 0.25,
                      end: 0.58,
                      offset: const Offset(30, 12),
                      scale: 0.93,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth > 650;

                          return Text(
                            'for every moment.',
                            style: TextStyle(
                              fontSize: wide ? 46 : 33,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: AppColors.pinkDark,
                              letterSpacing: -1.4,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    _reveal(
                      start: 0.38,
                      end: 0.68,
                      offset: const Offset(0, 16),
                      child: const Text(
                        'Temukan rangkaian bunga spesial untuk '
                        'orang tersayang.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          height: 1.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 27),
                    _reveal(
                      start: 0.52,
                      end: 0.88,
                      offset: const Offset(0, 25),
                      scale: 0.94,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(19),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.pinkDark.withOpacity(0.1),
                              blurRadius: 25,
                              offset: const Offset(0, 9),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: searchController,
                          onChanged: _onSearchChanged,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Cari bunga impianmu...',
                            hintStyle: const TextStyle(
                              color: AppColors.textLight,
                              fontSize: 13,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.pinkDark,
                              size: 23,
                            ),
                            suffixIcon: searchController.text.isNotEmpty
                                ? IconButton(
                                    onPressed: _clearSearch,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 19,
                                    ),
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 17,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(19),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(19),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(19),
                              borderSide: const BorderSide(
                                color: AppColors.pink,
                                width: 1.2,
                              ),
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
        ],
      ),
    );
  }

  // ============================================================
  // COMMIT 9 — CUSTOM BOUQUET BANNER
  // ============================================================

  Widget _buildCustomBouquetBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AnimatedBuilder(
        animation: _ambientController,
        builder: (context, child) {
          final movement = math.sin(
            _ambientController.value * math.pi * 2,
          );

          return Transform.translate(
            offset: Offset(0, movement * 3),
            child: child,
          );
        },
        child: AnimatedScale(
          scale: _bannerPressed ? 0.975 : 1,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(27),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: openCustomBouquet,
              onHighlightChanged: (value) {
                setState(() {
                  _bannerPressed = value;
                });
              },
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF873454),
                      Color(0xFFB84F75),
                      Color(0xFFE29BB0),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(27),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.pinkDark.withOpacity(0.2),
                      blurRadius: 25,
                      offset: const Offset(0, 11),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -70,
                      right: -45,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.12),
                            width: 30,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -55,
                      left: 130,
                      child: Container(
                        width: 125,
                        height: 125,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.055),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 22,
                      bottom: 15,
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _ambientController,
                          builder: (context, child) {
                            final value = math.sin(
                              _ambientController.value * math.pi * 2,
                            );

                            return Transform.rotate(
                              angle: value * 0.12,
                              child: Transform.scale(
                                scale: 1 + (value * 0.045),
                                child: child,
                              ),
                            );
                          },
                          child: Icon(
                            Icons.local_florist_rounded,
                            size: 120,
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(23),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.25),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'MADE JUST FOR YOU',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 17),
                                const Text(
                                  'Your Flower,',
                                  style: TextStyle(
                                    fontSize: 25,
                                    color: Colors.white,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w400,
                                    height: 1.2,
                                  ),
                                ),
                                const Text(
                                  'Your Story.',
                                  style: TextStyle(
                                    fontSize: 28,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  'Racik buket spesial sesuai seleramu.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withOpacity(0.9),
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 19),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Buat Buket',
                                        style: TextStyle(
                                          color: AppColors.pinkDark,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(width: 9),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        color: AppColors.pinkDark,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.card_giftcard_rounded,
                            size: 55,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMIT 10 — CATEGORY ANIMATION
  // ============================================================

  Widget _buildCategories() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = categories[index];
          final selected = category == item;

          return AnimatedScale(
            scale: selected ? 1.045 : 1,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: selected ? AppColors.pinkDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? AppColors.pinkDark : AppColors.divider,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.pinkDark.withOpacity(0.17),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : [],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    if (category == item) return;

                    setState(() {
                      category = item;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 19),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: TextStyle(
                          color: selected ? Colors.white : AppColors.muted,
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        child: Text(item),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // COMMIT 11 — SECTION TITLE
  // ============================================================

  Widget _sectionTitle({
    required String title,
    String? subtitle,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                    letterSpacing: -0.7,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  // ============================================================
  // COMMIT 12 — EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return SliverToBoxAdapter(
      child: _ScrollReveal(
        controller: _homeScrollController,
        index: 0,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 50),
          child: Center(
            child: Column(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.65, end: 1),
                  duration: const Duration(milliseconds: 850),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 95,
                    height: 95,
                    decoration: const BoxDecoration(
                      color: AppColors.pinkLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.local_florist_outlined,
                      size: 45,
                      color: AppColors.pinkDark,
                    ),
                  ),
                ),
                const SizedBox(height: 19),
                const Text(
                  'Belum ada bunga yang cocok',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Coba kata kunci atau kategori lainnya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.7,
                  ),
                ),
                const SizedBox(height: 19),
                OutlinedButton.icon(
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Lihat Semua Bunga'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMIT 13 — PRODUCT GRID & SCROLL ANIMATION
  // ============================================================

  Widget _buildProductGrid(List<FlowerProduct> products) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;

          final crossAxisCount = width >= 1050
              ? 4
              : width >= 650
                  ? 3
                  : 2;

          final cardWidth =
              (width - ((crossAxisCount - 1) * 15)) / crossAxisCount;

          final cardHeight = cardWidth < 180 ? 285.0 : 310.0;

          return SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = products[index];

                return _ScrollReveal(
                  key: ValueKey(
                    'product-${category}_${searchController.text}_${product.id}',
                  ),
                  controller: _homeScrollController,
                  index: index,
                  child: ProductCard(
                    product: product,
                    isFavorite: favorites.contains(product.id),
                    onTap: () => openDetail(product),
                    onFavorite: () {
                      setState(() {
                        if (!favorites.add(product.id)) {
                          favorites.remove(product.id);
                        }
                      });
                    },
                    onAddToCart: () => addToCart(product),
                  ),
                );
              },
              childCount: products.length,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisExtent: cardHeight,
              mainAxisSpacing: 17,
              crossAxisSpacing: 15,
            ),
          );
        },
      ),
    );
  }

// ============================================================
// FIREBASE — SUBMIT CUSTOMER REVIEW
// ============================================================

Future<void> _showReviewDialog(List<FlowerProduct> products) async {
  final user = FirebaseAuth.instance.currentUser;

  if (!widget.isLoggedIn || user == null) {
    widget.onRequireLogin();
    return;
  }

  if (!user.emailVerified) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Silakan verifikasi email terlebih dahulu.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  final commentController = TextEditingController();
  final productNames = products.map((product) => product.name).toList();

  if (!productNames.contains('Custom Bouquet')) {
    productNames.add('Custom Bouquet');
  }

  String selectedProduct = productNames.isNotEmpty
      ? productNames.first
      : 'Custom Bouquet';

  int selectedRating = 5;
  bool submitting = false;

  await showDialog(
    context: context,
    barrierDismissible: !submitting,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Share Your Story',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Bagikan pengalamanmu bersama Flo Bucket.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 23),

                    const Text(
                      'Pilih produk',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      value: selectedProduct,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFFFF7F8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: productNames.map((name) {
                        return DropdownMenuItem(
                          value: name,
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedProduct = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Berikan rating',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 9),

                    Row(
                      children: List.generate(5, (index) {
                        final rating = index + 1;

                        return IconButton(
                          onPressed: () {
                            setDialogState(() {
                              selectedRating = rating;
                            });
                          },
                          icon: Icon(
                            rating <= selectedRating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: const Color(0xFFE5AA50),
                            size: 31,
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Ceritakan pengalamanmu',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),

                    TextField(
                      controller: commentController,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: 'Tuliskan ulasanmu di sini...',
                        filled: true,
                        fillColor: const Color(0xFFFFF7F8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                final comment =
                                    commentController.text.trim();

                                if (comment.length < 10) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Ulasan minimal 10 karakter.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                setDialogState(() {
                                  submitting = true;
                                });

                                try {
                                  final currentUser =
                                      FirebaseAuth.instance.currentUser;

                                  if (currentUser == null ||
                                      !currentUser.emailVerified) {
                                    throw Exception(
                                      'Akun belum terverifikasi.',
                                    );
                                  }

                                  final displayName =
                                      currentUser.displayName?.trim();

                                  final name = displayName != null &&
                                          displayName.isNotEmpty
                                      ? displayName
                                      : currentUser.email!
                                          .split('@')
                                          .first;

                                  await FirebaseFirestore.instance
                                      .collection('reviews')
                                      .add({
                                    'userId': currentUser.uid,
                                    'name': name,
                                    'product': selectedProduct,
                                    'rating': selectedRating,
                                    'comment': comment,
                                    'createdAt':
                                        FieldValue.serverTimestamp(),
                                  });

                                  if (!mounted) return;

                                  Navigator.pop(dialogContext);

                                  ScaffoldMessenger.of(this.context)
                                    .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Terima kasih! Ulasan berhasil dikirim.',
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                                } catch (e) {
                                  setDialogState(() {
                                    submitting = false;
                                  });

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Gagal mengirim ulasan: $e',
                                      ),
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.pinkDark,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Kirim Ulasan',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );

  commentController.dispose();
}
  // ============================================================
// COMMIT 14 — FIREBASE CUSTOMER REVIEWS
// ============================================================

Widget _buildReviews(List<FlowerProduct> products) {
  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('reviews')
        .orderBy('createdAt', descending: true)
        .snapshots(),
    builder: (context, snapshot) {
      final customerReviews = <_CustomerReview>[];

      if (snapshot.hasData) {
        for (final document in snapshot.data!.docs) {
          final data = document.data();

          customerReviews.add(
            _CustomerReview(
              name: data['name']?.toString() ?? 'Flo Bucket Customer',
              initials: _getInitials(
                data['name']?.toString() ?? 'FC',
              ),
              product: data['product']?.toString() ?? 'Flower Collection',
              rating: (data['rating'] as num?)?.toInt() ?? 5,
              comment: data['comment']?.toString() ?? '',
              isSample: false,
            ),
          );
        }
      }

      final reviews = [
        ...customerReviews,
        ..._reviews,
      ];

      final totalRating = customerReviews.fold<int>(
        0,
        (total, review) => total + review.rating,
      );

      final averageRating = customerReviews.isNotEmpty
          ? (totalRating / customerReviews.length).toStringAsFixed(1)
          : '4.9';

      final reviewCount = customerReviews.length;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            title: 'Words from the Heart',
            subtitle: 'Cerita dan kesan dari pelanggan Flo Bucket.',
            trailing: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: AppColors.pinkLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'CUSTOMER LOVE',
                style: TextStyle(
                  color: AppColors.pinkDark,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFFF1F4),
                    Color(0xFFFFFAF8),
                  ],
                ),
                borderRadius: BorderRadius.circular(23),
                border: Border.all(
                  color: AppColors.pink.withOpacity(0.15),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.pinkDark.withOpacity(0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        averageRating,
                        style: const TextStyle(
                          fontSize: 35,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const Row(
                        children: [
                          Icon(Icons.star_rounded,
                              color: Color(0xFFE5AA50), size: 14),
                          Icon(Icons.star_rounded,
                              color: Color(0xFFE5AA50), size: 14),
                          Icon(Icons.star_rounded,
                              color: Color(0xFFE5AA50), size: 14),
                          Icon(Icons.star_rounded,
                              color: Color(0xFFE5AA50), size: 14),
                          Icon(Icons.star_rounded,
                              color: Color(0xFFE5AA50), size: 14),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 19),
                  Container(
                    height: 48,
                    width: 1,
                    color: AppColors.pink.withOpacity(0.2),
                  ),
                  const SizedBox(width: 17),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Made with love, loved by you.',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          reviewCount > 0
                              ? '$reviewCount ulasan pelanggan telah dibagikan.'
                              : 'Setiap rangkaian bunga memiliki cerita tersendiri.',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Material(
              color: AppColors.pinkDark,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => _showReviewDialog(products),
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.rate_review_outlined,
                        color: Colors.white,
                        size: 17,
                      ),
                      SizedBox(width: 9),
                      Text(
                        'Tulis Ulasanmu',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 19),

          SizedBox(
            height: 246,
            child: PageView.builder(
              controller: _reviewPageController,
              itemCount: reviews.length,
              onPageChanged: (index) {
                setState(() {
                  _activeReview = index;
                });
              },
              itemBuilder: (context, index) {
                final review = reviews[index];

                return AnimatedBuilder(
                  animation: _reviewPageController,
                  builder: (context, child) {
                    double page = _activeReview.toDouble();

                    if (_reviewPageController.hasClients &&
                        _reviewPageController.position.hasContentDimensions) {
                      page = _reviewPageController.page ?? page;
                    }

                    final distance =
                        (page - index).abs().clamp(0.0, 1.0);

                    return Transform.scale(
                      scale: 1 - (distance * 0.045),
                      child: child,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 5,
                      right: 10,
                      bottom: 8,
                    ),
                    child: _ReviewCard(review: review),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 7),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                Row(
                  children: List.generate(
                    reviews.length,
                    (index) {
                      final selected = _activeReview == index;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(right: 5),
                        width: selected ? 23 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.pinkDark
                              : AppColors.pink.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      );
                    },
                  ),
                ),
                const Spacer(),
                _reviewArrowButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: () {
                    if (_activeReview > 0) {
                      _reviewPageController.previousPage(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                ),
                const SizedBox(width: 9),
                _reviewArrowButton(
                  icon: Icons.arrow_forward_rounded,
                  onTap: () {
                    if (_activeReview < reviews.length - 1) {
                      _reviewPageController.nextPage(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(22, 12, 22, 0),
            child: Text(
              'Ulasan pelanggan ditampilkan dari Firebase. '
              'Ulasan contoh ditandai secara terpisah.',
              style: TextStyle(
                fontSize: 9,
                color: AppColors.textLight,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      );
    },
  );
}

String _getInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));

  if (parts.isEmpty) return 'FC';

  if (parts.length == 1) {
    return parts.first.isNotEmpty
        ? parts.first.substring(0, 1).toUpperCase()
        : 'FC';
  }

  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

  Widget _reviewArrowButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.divider),
          ),
          child: Icon(
            icon,
            color: AppColors.pinkDark,
            size: 17,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMIT 15 — ABOUT FLO BUCKET
  // ============================================================

  Widget _buildAboutSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 39, 20, 15),
      child: AnimatedBuilder(
        animation: _aboutController,
        builder: (context, child) {
          final movement = math.sin(
            _aboutController.value * math.pi * 2,
          );

          return Transform.translate(
            offset: Offset(0, movement * 2),
            child: child,
          );
        },
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFF7F5),
                Color(0xFFF8E7EA),
                Color(0xFFF4E1E6),
              ],
            ),
            borderRadius: BorderRadius.circular(29),
            border: Border.all(
              color: AppColors.pink.withOpacity(0.13),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.pinkDark.withOpacity(0.07),
                blurRadius: 25,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 620;

              final story = _buildAboutStory();

              final visual = _buildAboutVisual();

              return Padding(
                padding: const EdgeInsets.all(23),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 6,
                            child: story,
                          ),
                          const SizedBox(width: 28),
                          Expanded(
                            flex: 5,
                            child: visual,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          visual,
                          const SizedBox(height: 26),
                          story,
                        ],
                      ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAboutStory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.75),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.roseGold,
                size: 13,
              ),
              SizedBox(width: 7),
              Text(
                'OUR STORY',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: AppColors.pinkDark,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 19),

        const Text(
          'A Little Beauty\nin Every Bloom.',
          style: TextStyle(
            fontSize: 28,
            height: 1.18,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
            letterSpacing: -1,
          ),
        ),

        const SizedBox(height: 14),

        const Text(
          'Flo Bucket hadir untuk menjadikan setiap bunga '
          'sebagai bagian dari cerita dan momen istimewa. '
          'Kami percaya bahwa keindahan sederhana dapat '
          'menyampaikan perasaan yang begitu bermakna.',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            height: 1.9,
          ),
        ),

        const SizedBox(height: 20),

        _aboutValue(
          icon: Icons.favorite_rounded,
          title: 'Made with Love',
          subtitle: 'Setiap rangkaian dibuat dengan perhatian.',
        ),

        const SizedBox(height: 13),

        _aboutValue(
          icon: Icons.spa_rounded,
          title: 'Beauty in Details',
          subtitle: 'Mengutamakan keindahan setiap detail.',
        ),

        const SizedBox(height: 13),

        _aboutValue(
          icon: Icons.card_giftcard_rounded,
          title: 'Meaningful Moments',
          subtitle: 'Menghadirkan bunga untuk setiap cerita.',
        ),

        const SizedBox(height: 22),

        Material(
          color: AppColors.pinkDark,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onExploreTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 17,
                vertical: 13,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Explore Our Collection',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 900),
                    builder: (context, value, child) {
                      return Transform.translate(
                        offset: Offset(value * 3, 0),
                        child: child,
                      );
                    },
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: Colors.white,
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

  Widget _aboutValue({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.85),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: AppColors.pinkDark,
            size: 17,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAboutVisual() {
    return AspectRatio(
      aspectRatio: 0.95,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFE8C5CF),
                    Color(0xFFF9E8E8),
                    Color(0xFFDCAAB9),
                  ],
                ),
              ),
            ),

            Positioned(
              top: -35,
              right: -30,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.24),
                ),
              ),
            ),

            Positioned(
              bottom: -55,
              left: -40,
              child: Container(
                width: 175,
                height: 175,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.pinkDark.withOpacity(0.08),
                ),
              ),
            ),

            Center(
              child: AnimatedBuilder(
                animation: _aboutController,
                builder: (context, child) {
                  final value = math.sin(
                    _aboutController.value * math.pi * 2,
                  );

                  return Transform.translate(
                    offset: Offset(0, value * 9),
                    child: Transform.rotate(
                      angle: value * 0.055,
                      child: child,
                    ),
                  );
                },
                child: Container(
                  width: 145,
                  height: 145,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.55),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.75),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.pinkDark.withOpacity(0.1),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.local_florist_rounded,
                    size: 88,
                    color: AppColors.pinkDark,
                  ),
                ),
              ),
            ),

            Positioned(
              top: 24,
              left: 20,
              child: _floatingDecoration(
                Icons.auto_awesome_rounded,
                23,
              ),
            ),

            Positioned(
              top: 70,
              right: 23,
              child: _floatingDecoration(
                Icons.spa_rounded,
                27,
              ),
            ),

            Positioned(
              bottom: 70,
              left: 24,
              child: _floatingDecoration(
                Icons.favorite_rounded,
                20,
              ),
            ),

            Positioned(
              bottom: 22,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Text(
                  'FLOWERS MADE WITH LOVE',
                  style: TextStyle(
                    color: AppColors.pinkDark,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _floatingDecoration(IconData icon, double size) {
    return AnimatedBuilder(
      animation: _aboutController,
      builder: (context, child) {
        final value = math.sin(
          (_aboutController.value * math.pi * 2) + size,
        );

        return Transform.translate(
          offset: Offset(0, value * 5),
          child: Transform.rotate(
            angle: value * 0.12,
            child: child,
          ),
        );
      },
      child: Icon(
        icon,
        size: size,
        color: Colors.white.withOpacity(0.9),
      ),
    );
  }

  // ============================================================
  // COMMIT 16 — MAIN HOME DASHBOARD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FlowerProduct>>(
      stream: ProductService.instance.watchActiveProducts(),
      builder: (context, productSnapshot) {
        final products = productSnapshot.data ?? flowerProducts;

        final filteredProducts = products.where((product) {
          final matchesCategory =
              category == 'All' || product.category == category;

          final matchesSearch = product.name.toLowerCase().contains(
                searchController.text.trim().toLowerCase(),
              );

          return matchesCategory && matchesSearch;
        }).toList();

        return CustomScrollView(
          controller: _homeScrollController,
          key: const PageStorageKey<String>('flo-bucket-home'),
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _buildHeader(),
            ),

            SliverToBoxAdapter(
              child: _sectionReveal(
                index: 1,
                child: _sectionTitle(
                  title: 'Made with love',
                  subtitle: 'Buket personal untuk momen istimewa.',
                  trailing: TextButton(
                    onPressed: openCustomBouquet,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.pinkDark,
                    ),
                    child: const Text(
                      'Custom',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionReveal(
                index: 2,
                child: _buildCustomBouquetBanner(),
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionReveal(
                index: 3,
                child: _sectionTitle(
                  title: 'Discover Flowers',
                  subtitle: 'Temukan bunga favoritmu hari ini.',
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionReveal(
                index: 4,
                child: _buildCategories(),
              ),
            ),

            SliverToBoxAdapter(
              child: _sectionReveal(
                index: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 27, 22, 14),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Pilihan untukmu',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.3),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          '${filteredProducts.length} produk',
                          key: ValueKey(filteredProducts.length),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (filteredProducts.isEmpty)
              _buildEmptyState()
            else
              _buildProductGrid(filteredProducts),

            // CUSTOMER REVIEWS
SliverToBoxAdapter(
  child: _sectionReveal(
    index: 6,
    child: _buildReviews(products),
  ),
),

            // ABOUT FLO BUCKET
            SliverToBoxAdapter(
              child: _sectionReveal(
                index: 7,
                child: Column(
                  children: [
                    _sectionTitle(
                      title: 'A Story Behind Flo Bucket',
                      subtitle: 'Mengenal lebih dekat dengan kami.',
                    ),
                    _buildAboutSection(),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 45),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// COMMIT 17 — CUSTOMER REVIEW MODEL
// ============================================================

class _CustomerReview {
  final String name;
  final String initials;
  final String product;
  final int rating;
  final String comment;
  final bool isSample;

  const _CustomerReview({
    required this.name,
    required this.initials,
    required this.product,
    required this.rating,
    required this.comment,
    this.isSample = true,
  });
}


class _ReviewCard extends StatefulWidget {
  final _CustomerReview review;

  const _ReviewCard({
    required this.review,
  });

  @override
  State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool _hovered = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final review = widget.review;

    return MouseRegion(
      onEnter: (_) {
        setState(() {
          _hovered = true;
        });
      },
      onExit: (_) {
        setState(() {
          _hovered = false;
        });
      },
      child: AnimatedScale(
        scale: _hovered ? 1.015 : 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: _hovered
                  ? AppColors.pink.withOpacity(0.35)
                  : AppColors.divider.withOpacity(0.7),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.pinkDark.withOpacity(
                  _hovered ? 0.11 : 0.055,
                ),
                blurRadius: _hovered ? 25 : 16,
                offset: Offset(0, _hovered ? 9 : 5),
              ),
            ],
          ),
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: _controller,
              curve: Curves.easeOut,
            ),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0.08),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: _controller,
                  curve: Curves.easeOutCubic,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 43,
                        height: 43,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFF3D9E1),
                              Color(0xFFE8B8C8),
                            ],
                          ),
                        ),
                        child: Center(
                          child: Text(
                            review.initials,
                            style: const TextStyle(
                              color: AppColors.pinkDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              review.name,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              review.product,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.format_quote_rounded,
                        color: Color(0xFFE8C1CD),
                        size: 30,
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: List.generate(
                      5,
                      (index) => Icon(
                        index < review.rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: const Color(0xFFE5AA50),
                        size: 16,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: Text(
                      '"${review.comment}"',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 11,
                        height: 1.75,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: AppColors.pinkDark,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Text(
  review.isSample ? 'Sample review' : 'Customer review',
  style: TextStyle(
    color: review.isSample
        ? AppColors.muted
        : AppColors.pinkDark,
    fontSize: 9,
    fontWeight: FontWeight.w600,
  ),
),
                      const Spacer(),
                      const Text(
                        'FLO BUCKET',
                        style: TextStyle(
                          color: AppColors.pinkDark,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// COMMIT 19 — VIEWPORT SCROLL REVEAL WIDGET
// ============================================================

class _ScrollReveal extends StatefulWidget {
  final ScrollController controller;
  final Widget child;
  final int index;

  const _ScrollReveal({
    super.key,
    required this.controller,
    required this.child,
    required this.index,
  });

  @override
  State<_ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<_ScrollReveal>
    with SingleTickerProviderStateMixin {
  final GlobalKey _targetKey = GlobalKey();

  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;

  bool _started = false;

  @override
  void initState() {
    super.initState();

    final duration = Duration(
      milliseconds: 720 + ((widget.index % 3) * 100),
    );

    _controller = AnimationController(
      vsync: this,
      duration: duration,
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    final beginOffset = switch (widget.index % 3) {
      1 => const Offset(-0.055, 0.035),
      2 => const Offset(0.055, 0.035),
      _ => const Offset(0, 0.105),
    };

    _slide = Tween<Offset>(
      begin: beginOffset,
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _scale = Tween<double>(
      begin: 0.975,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    widget.controller.addListener(_checkVisibility);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkVisibility();
    });
  }

  @override
  void didUpdateWidget(covariant _ScrollReveal oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_checkVisibility);
      widget.controller.addListener(_checkVisibility);
    }
  }

  void _checkVisibility() {
    if (_started || !mounted || !widget.controller.hasClients) {
      return;
    }

    final targetContext = _targetKey.currentContext;

    if (targetContext == null) return;

    final renderObject = targetContext.findRenderObject();

    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return;
    }

    final top = renderObject.localToGlobal(Offset.zero).dy;
    final bottom = top + renderObject.size.height;
    final screenHeight = MediaQuery.sizeOf(context).height;

    final isVisible = top < screenHeight * 0.92 &&
        bottom > screenHeight * 0.05;

    if (!isVisible) return;

    _started = true;
    widget.controller.removeListener(_checkVisibility);

    final delay = Duration(
      milliseconds: (widget.index % 4) * 65,
    );

    Future.delayed(delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_checkVisibility);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: _targetKey,
      width: double.infinity,
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: ScaleTransition(
            scale: _scale,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
