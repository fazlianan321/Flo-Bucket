
import 'dart:async';

import 'package:flutter/material.dart';

import '../models/flower_product.dart';
import '../services/cart_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'custom_bouquet_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final FlowerProduct product;

  const ProductDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen>
    with TickerProviderStateMixin {
  // ============================================================
  // COMMIT 1 — STATE & ANIMATION CONTROLLERS
  // ============================================================

  bool _isAdding = false;
  late final AnimationController _entranceController;
  late final AnimationController _imageController;
  Timer? _cartTimer;

  FlowerProduct get product => widget.product;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );

    _imageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    );

    _entranceController.forward();
    _imageController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _cartTimer?.cancel();
    _entranceController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  // ============================================================
  // COMMIT 2 — REUSABLE ENTRANCE ANIMATION
  // ============================================================

  Widget _reveal({
    required Widget child,
    required double start,
    required double end,
    double distance = 22,
  }) {
    return AnimatedBuilder(
      animation: _entranceController,
      child: child,
      builder: (context, child) {
        final progress = Curves.easeOutCubic.transform(
          ((_entranceController.value - start) / (end - start))
              .clamp(0.0, 1.0),
        );

        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, distance * (1 - progress)),
            child: child,
          ),
        );
      },
    );
  }

  // ============================================================
  // COMMIT 3 — ADD TO CART
  // ============================================================

  void _addToCart() {
    if (_isAdding) return;

    setState(() {
      _isAdding = true;
    });

    CartService.instance.addProduct(product);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${product.name} berhasil ditambahkan ke keranjang',
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          duration: const Duration(seconds: 2),
        ),
      );

    _cartTimer?.cancel();
    _cartTimer = Timer(
      const Duration(milliseconds: 1100),
      () {
        if (!mounted) return;

        setState(() {
          _isAdding = false;
        });
      },
    );
  }

  // ============================================================
  // COMMIT 4 — CUSTOM BOUQUET NAVIGATION
  // ============================================================

  void _openCustomBouquet() {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, animation, secondaryAnimation) =>
            const CustomBouquetScreen(),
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
                begin: const Offset(0.04, 0.03),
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
  // COMMIT 5 — PRODUCT IMAGE
  // ============================================================

  Widget _buildProductImage() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Hero(
          tag: 'flower-image-${product.id}',
          child: Image.network(
            product.image,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;

              return Container(
                color: AppColors.ivory,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 30,
                      height: 30,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.pinkDark,
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded /
                                progress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Preparing your bloom...',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: AppColors.ivory,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.local_florist_rounded,
                  size: 76,
                  color: AppColors.pink,
                ),
              );
            },
          ),
        ),

        // Soft moving image overlay.
        AnimatedBuilder(
          animation: _imageController,
          builder: (context, child) {
            final value = _imageController.value;

            return Positioned(
              right: -35 + (value * 25),
              top: 60 + (value * 18),
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: value * 0.12,
                  child: Icon(
                    Icons.local_florist_rounded,
                    size: 155,
                    color: Colors.white.withOpacity(0.09),
                  ),
                ),
              ),
            );
          },
        ),

        // Bottom gradient.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 155,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.40),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Product category.
        Positioned(
          left: 22,
          bottom: 24,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.96),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.spa_rounded,
                  size: 15,
                  color: AppColors.pinkDark,
                ),
                const SizedBox(width: 7),
                Text(
                  product.category,
                  style: const TextStyle(
                    color: AppColors.pinkDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // COMMIT 6 — PRODUCT INTRODUCTION
  // ============================================================

  Widget _buildIntroduction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 2,
              decoration: BoxDecoration(
                color: AppColors.roseGold,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              'FLOWERS, WITH LOVE',
              style: TextStyle(
                color: AppColors.roseGold,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
          ],
        ),

        const SizedBox(height: 13),

        Text(
          product.name,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 29,
            fontWeight: FontWeight.w800,
            height: 1.2,
            letterSpacing: -0.8,
          ),
        ),

        const SizedBox(height: 17),

        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF2D9),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 17,
                    color: Color(0xFFD89B32),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    product.rating.toStringAsFixed(1),
                    style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 11),
            const Icon(
              Icons.verified_outlined,
              size: 17,
              color: AppColors.green,
            ),
            const SizedBox(width: 5),
            const Expanded(
              child: Text(
                'Pilihan bunga Flo Bucket',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // COMMIT 7 — PREMIUM PRICE CARD
  // ============================================================

  Widget _buildPriceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            Color(0xFFFFF8F7),
          ],
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.divider,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.pinkDark.withOpacity(0.045),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HARGA PRODUK',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatRupiah(product.price),
                  style: const TextStyle(
                    color: AppColors.pinkDark,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.pinkLight.withOpacity(0.65),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: AppColors.pinkDark,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMMIT 8 — PRODUCT DESCRIPTION
  // ============================================================

  Widget _buildDescription() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tentang Bunga Ini',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 11),
        Text(
          product.description,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 13,
            height: 1.85,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // COMMIT 9 — PACKAGING INFORMATION
  // ============================================================

  Widget _buildPackagingInformation() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.pinkLight.withOpacity(0.48),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.pink.withOpacity(0.08),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.local_shipping_outlined,
            color: AppColors.pinkDark,
            size: 26,
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dikemas dengan penuh perhatian',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Bunga dikemas dengan hati-hati agar tampil '
                  'cantik saat diterima.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.7,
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
  // COMMIT 10 — CUSTOM BOUQUET SECTION
  // ============================================================

  Widget _buildCustomBouquetSection() {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF0F4),
            Color(0xFFFFFAF7),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.pink.withOpacity(0.13),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.pinkDark,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'MAKE IT PERSONAL',
                  style: TextStyle(
                    color: AppColors.roseGold,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Jadikan Momen Lebih Spesial',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 7),

          const Text(
            'Buat rangkaian bunga sesuai selera dan '
            'ekspresikan perasaan dengan cara yang lebih personal.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.7,
            ),
          ),

          const SizedBox(height: 17),

          SizedBox(
            width: double.infinity,
            height: 49,
            child: OutlinedButton.icon(
              onPressed: _openCustomBouquet,
              icon: const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
              ),
              label: const Text(
                'Buat Buket Custom',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMMIT 11 — BOTTOM PURCHASE BAR
  // ============================================================

  Widget _buildPurchaseBar() {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(18, 10, 18, 12),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 850),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.divider,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.text.withOpacity(0.07),
              blurRadius: 22,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 9),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total harga',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatRupiah(product.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.pinkDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              flex: 2,
              child: SizedBox(
                height: 49,
                child: FilledButton(
                  onPressed: _isAdding ? null : _addToCart,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.pinkDark,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.green,
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (child, animation) {
                      return ScaleTransition(
                        scale: animation,
                        child: FadeTransition(
                          opacity: animation,
                          child: child,
                        ),
                      );
                    },
                    child: _isAdding
                        ? const Row(
                            key: ValueKey('added'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                              ),
                              SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'Ditambahkan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Row(
                            key: ValueKey('add'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.shopping_bag_outlined,
                                size: 18,
                              ),
                              SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'Tambah ke Keranjang',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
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
  // COMMIT 12 — MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 410,
            pinned: true,
            stretch: true,
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,

            leading: Padding(
              padding: const EdgeInsets.all(7),
              child: Material(
                color: Colors.white.withOpacity(0.94),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Kembali',
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.text,
                    size: 20,
                  ),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ),

            actions: [
              Padding(
                padding: const EdgeInsets.all(7),
                child: Material(
                  color: Colors.white.withOpacity(0.94),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Bagikan produk',
                    icon: const Icon(
                      Icons.ios_share_rounded,
                      color: AppColors.text,
                      size: 19,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Fitur berbagi produk belum tersedia.',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                    },
                  ),
                ),
              ),
            ],

            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.fadeTitle,
              ],
              background: _buildProductImage(),
            ),
          ),

          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 850,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    27,
                    22,
                    125,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _reveal(
                        start: 0.05,
                        end: 0.48,
                        child: _buildIntroduction(),
                      ),

                      const SizedBox(height: 25),

                      _reveal(
                        start: 0.15,
                        end: 0.58,
                        child: _buildPriceCard(),
                      ),

                      const SizedBox(height: 30),

                      _reveal(
                        start: 0.23,
                        end: 0.65,
                        child: _buildDescription(),
                      ),

                      const SizedBox(height: 27),

                      _reveal(
                        start: 0.3,
                        end: 0.72,
                        child: _buildPackagingInformation(),
                      ),

                      const SizedBox(height: 28),

                      _reveal(
                        start: 0.38,
                        end: 0.82,
                        child: _buildCustomBouquetSection(),
                      ),

                      const SizedBox(height: 15),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: Center(
        child: _buildPurchaseBar(),
      ),
    );
  }
}
