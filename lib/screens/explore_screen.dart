
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../data/flower_data.dart';
import '../models/flower_product.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  final bool isLoggedIn;
  final VoidCallback onRequireLogin;

  const ExploreScreen({
    super.key,
    required this.isLoggedIn,
    required this.onRequireLogin,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with TickerProviderStateMixin {

  // ============================================================
  // COMMIT 1 — STATE & ANIMATION CONTROLLERS
  // ============================================================

  final TextEditingController searchController =
      TextEditingController();

  late final AnimationController _entranceController;
  late final AnimationController _flowerController;

  String query = '';
  String selectedCategory = 'All';

  final List<String> categories = [
    'All',
    'Bouquets',
    'Fresh Flower',
    'Indoor Plant',
  ];

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _flowerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6500),
    );

    _entranceController.forward();
    _flowerController.repeat(reverse: true);
  }

  @override
  void dispose() {
    searchController.dispose();
    _entranceController.dispose();
    _flowerController.dispose();
    super.dispose();
  }

  // ============================================================
  // COMMIT 2 — REUSABLE STAGGERED ENTRANCE ANIMATION
  // ============================================================

  Widget _entrance({
    required Widget child,
    required double start,
    required double end,
    double distance = 24,
    double scale = 0.97,
    Curve curve = Curves.easeOutCubic,
  }) {
    return AnimatedBuilder(
      animation: _entranceController,
      child: child,
      builder: (context, child) {
        final rawProgress = (
          (_entranceController.value - start) / (end - start)
        ).clamp(0.0, 1.0);

        final progress = curve.transform(rawProgress);

        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(
              0,
              distance * (1 - progress),
            ),
            child: Transform.scale(
              scale: scale + ((1 - scale) * progress),
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // COMMIT 3 — ADD TO CART
  // ============================================================

  void addToCart(FlowerProduct product) {
    if (!widget.isLoggedIn) {
      widget.onRequireLogin();
      return;
    }

    CartService.instance.addProduct(product);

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
                  '${product.name} berhasil ditambahkan ke keranjang',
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
  // COMMIT 4 — PRODUCT DETAIL TRANSITION
  // ============================================================

  void openDetail(FlowerProduct product) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 550),
        reverseTransitionDuration:
            const Duration(milliseconds: 400),
        pageBuilder: (_, animation, secondaryAnimation) =>
            ProductDetailScreen(product: product),
        transitionsBuilder:
            (_, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.045, 0.025),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(
                  begin: 0.975,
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
  // COMMIT 5 — PREMIUM STAGGERED HEADER
  // ============================================================

  Widget _buildHeader() {
    return _entrance(
      start: 0,
      end: 0.38,
      distance: -38,
      scale: 0.965,
      curve: Curves.easeOutCubic,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(23, 25, 23, 29),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF1D5E0),
              Color(0xFFFFF8F5),
              Color(0xFFF7E8EC),
            ],
          ),
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(34),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 700;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1000,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // FLOATING FLOWER DECORATION
                    Positioned(
                      right: -12,
                      top: -12,
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _flowerController,
                          builder: (context, child) {
                            final value = _flowerController.value;

                            return Transform.translate(
                              offset: Offset(
                                0,
                                math.sin(value * math.pi) * 10,
                              ),
                              child: Transform.rotate(
                                angle: math.sin(
                                  value * math.pi,
                                ) * 0.10,
                                child: child,
                              ),
                            );
                          },
                          child: Icon(
                            Icons.local_florist_rounded,
                            size: isWide ? 165 : 130,
                            color: AppColors.pinkDark.withOpacity(
                              0.075,
                            ),
                          ),
                        ),
                      ),
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // ----------------------------------------
                        // BRAND & LOGO — POP UP
                        // ----------------------------------------

                        _entrance(
                          start: 0.12,
                          end: 0.43,
                          distance: -16,
                          scale: 0.82,
                          curve: Curves.easeOutBack,
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(17),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.4,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.pinkDark
                                          .withOpacity(0.09),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.explore_rounded,
                                  color: AppColors.pinkDark,
                                  size: 25,
                                ),
                              ),

                              const SizedBox(width: 12),

                              const Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'F L O   B U C K E T',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.text,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Discover your favorites',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.muted,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              Container(
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.85),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.roseGold
                                          .withOpacity(0.08),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.spa_outlined,
                                  size: 21,
                                  color: AppColors.roseGold,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 34),

                        // ----------------------------------------
                        // FIRST HEADLINE
                        // ----------------------------------------

                        _entrance(
                          start: 0.25,
                          end: 0.56,
                          distance: 24,
                          scale: 0.95,
                          child: Text(
                            'Find your',
                            style: TextStyle(
                              fontSize: isWide ? 39 : 31,
                              height: 1.15,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w400,
                              color: AppColors.text,
                              letterSpacing: -0.8,
                            ),
                          ),
                        ),

                        const SizedBox(height: 2),

                        // ----------------------------------------
                        // SECOND HEADLINE
                        // ----------------------------------------

                        _entrance(
                          start: 0.36,
                          end: 0.68,
                          distance: 27,
                          scale: 0.93,
                          curve: Curves.easeOutBack,
                          child: Text(
                            'perfect bloom.',
                            style: TextStyle(
                              fontSize: isWide ? 39 : 31,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: AppColors.pinkDark,
                              letterSpacing: -1,
                            ),
                          ),
                        ),

                        const SizedBox(height: 11),

                        // ----------------------------------------
                        // DESCRIPTION
                        // ----------------------------------------

                        _entrance(
                          start: 0.49,
                          end: 0.76,
                          distance: 17,
                          scale: 0.98,
                          child: const Text(
                            'Jelajahi koleksi bunga pilihan untuk setiap\n'
                            'momen berharga dalam hidupmu.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                              height: 1.65,
                            ),
                          ),
                        ),

                        const SizedBox(height: 25),

                        // ----------------------------------------
                        // SEARCH BAR — FINAL ENTRANCE
                        // ----------------------------------------

                        _entrance(
                          start: 0.63,
                          end: 0.96,
                          distance: 32,
                          scale: 0.91,
                          curve: Curves.easeOutBack,
                          child: _buildSearchField(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // COMMIT 6 — ANIMATED SEARCH FIELD
  // ============================================================

  Widget _buildSearchField() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: AppColors.pinkDark.withOpacity(
              query.isNotEmpty ? 0.13 : 0.07,
            ),
            blurRadius: query.isNotEmpty ? 24 : 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        onChanged: (value) {
          setState(() {
            query = value;
          });
        },
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Cari nama atau kategori bunga...',
          hintStyle: const TextStyle(
            fontSize: 12,
            color: AppColors.textLight,
          ),
          prefixIcon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            },
            child: Icon(
              query.isEmpty
                  ? Icons.search_rounded
                  : Icons.manage_search_rounded,
              key: ValueKey(query.isEmpty),
              color: AppColors.pinkDark,
              size: 23,
            ),
          ),
          suffixIcon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: child,
              );
            },
            child: query.isNotEmpty
                ? IconButton(
                    key: const ValueKey('clear-search'),
                    onPressed: () {
                      searchController.clear();
                      setState(() {
                        query = '';
                      });
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: AppColors.muted,
                    ),
                  )
                : const SizedBox(
                    key: ValueKey('empty-search'),
                    width: 12,
                  ),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 18,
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
    );
  }

  // ============================================================
  // COMMIT 7 — CATEGORY FILTER ANIMATIONS
  // ============================================================

  Widget _buildCategories() {
    return SizedBox(
      height: 47,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = categories[index];
          final isSelected = selectedCategory == item;

          return AnimatedScale(
            scale: isSelected ? 1 : 0.96,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.pinkDark
                    : Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: isSelected
                      ? AppColors.pinkDark
                      : AppColors.divider,
                ),
                boxShadow: isSelected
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
                  borderRadius: BorderRadius.circular(15),
                  onTap: () {
                    if (selectedCategory == item) return;

                    setState(() {
                      selectedCategory = item;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                    ),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : AppColors.muted,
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
  // COMMIT 8 — EMPTY STATE ANIMATION
  // ============================================================

  Widget _buildEmptyState() {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: TweenAnimationBuilder<double>(
            key: ValueKey(
              'empty-${selectedCategory}_$query',
            ),
            tween: Tween(begin: 0.75, end: 1),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutBack,
            builder: (context, value, child) {
              final progress = value.clamp(0.0, 1.0);

              return Opacity(
                opacity: progress,
                child: Transform.scale(
                  scale: value,
                  child: child,
                ),
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 94,
                  height: 94,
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
                const SizedBox(height: 21),
                const Text(
                  'Bunga tidak ditemukan',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Coba gunakan nama atau kategori bunga lainnya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 21),
                OutlinedButton.icon(
                  onPressed: () {
                    searchController.clear();
                    setState(() {
                      query = '';
                      selectedCategory = 'All';
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Lihat Semua Bunga'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.pinkDark,
                    side: const BorderSide(
                      color: AppColors.pink,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
  // COMMIT 9 — PRODUCT CARD ENTRANCE ANIMATION
  // ============================================================

  Widget _buildAnimatedProduct(
    FlowerProduct product,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(
        '${selectedCategory}_${query}_${product.id}',
      ),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: 550 + (index.clamp(0, 5) * 95).toInt(),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final progress = value.clamp(0.0, 1.0);

        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(
              0,
              28 * (1 - progress),
            ),
            child: Transform.scale(
              scale: 0.92 + (0.08 * progress),
              child: Transform.rotate(
                angle: (1 - progress) *
                    (index.isEven ? -0.025 : 0.025),
                child: child,
              ),
            ),
          ),
        );
      },
      child: ProductCard(
        product: product,
        isFavorite: false,
        onTap: () => openDetail(product),
        onFavorite: () {},
        onAddToCart: () => addToCart(product),
      ),
    );
  }

  // ============================================================
  // COMMIT 10 — EXPLORE MAIN CONTENT
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FlowerProduct>>(
      stream: ProductService.instance.watchActiveProducts(),
      builder: (context, snapshot) {
        final products = snapshot.data ?? flowerProducts;

        final filtered = products.where((product) {
          final searchText = query.trim().toLowerCase();

          final matchesSearch =
              product.name.toLowerCase().contains(searchText) ||
              product.category.toLowerCase().contains(searchText);

          final matchesCategory =
              selectedCategory == 'All' ||
              product.category == selectedCategory;

          return matchesSearch && matchesCategory;
        }).toList();

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [

            // HEADER
            SliverToBoxAdapter(
              child: _buildHeader(),
            ),

            // SECTION TITLE
            SliverToBoxAdapter(
              child: _entrance(
                start: 0.35,
                end: 0.72,
                distance: 22,
                scale: 0.97,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    28,
                    22,
                    15,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Explore Collection',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Temukan keindahan di setiap kelopak.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.pinkLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.pinkDark,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // CATEGORIES
            SliverToBoxAdapter(
              child: _entrance(
                start: 0.45,
                end: 0.79,
                distance: 18,
                scale: 0.97,
                child: _buildCategories(),
              ),
            ),

            // PRODUCT COUNT
            SliverToBoxAdapter(
              child: _entrance(
                start: 0.53,
                end: 0.84,
                distance: 16,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    25,
                    22,
                    14,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Our Flowers',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: animation,
                              child: child,
                            ),
                          );
                        },
                        child: Container(
                          key: ValueKey(filtered.length),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pinkLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${filtered.length} produk',
                            style: const TextStyle(
                              color: AppColors.pinkDark,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // PRODUCT GRID
            if (filtered.isEmpty)
              _buildEmptyState()
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  25,
                ),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = filtered[index];

                      return _buildAnimatedProduct(
                        product,
                        index,
                      );
                    },
                    childCount: filtered.length,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisExtent: 310,
                    mainAxisSpacing: 17,
                    crossAxisSpacing: 15,
                  ),
                ),
              ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 25),
            ),
          ],
        );
      },
    );
  }
}
