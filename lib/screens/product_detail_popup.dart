
import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/flower_product.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'custom_bouquet_screen.dart';

class ProductDetailPopup extends StatefulWidget {
  final FlowerProduct product;
  final VoidCallback onAddToCart;

  const ProductDetailPopup({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  State<ProductDetailPopup> createState() => _ProductDetailPopupState();
}

class _ProductDetailPopupState extends State<ProductDetailPopup>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _imageController;

  bool _adding = false;

  FlowerProduct get product => widget.product;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );

    _imageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6500),
    );

    _entranceController.forward();
    _imageController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  Widget _reveal({
    required Widget child,
    required double start,
    required double end,
    Offset offset = const Offset(0, 20),
    double scale = 0.97,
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
            offset: offset * (1 - progress),
            child: Transform.scale(
              scale: scale + ((1 - scale) * progress),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        );
      },
    );
  }

  void _addProduct() {
    if (_adding) return;

    setState(() => _adding = true);
    widget.onAddToCart();

    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) {
        setState(() => _adding = false);
      }
    });
  }

  void _openCustomBouquet() {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, animation, secondaryAnimation) =>
            const CustomBouquetScreen(),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Widget _buildImage() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(27),
      ),
      child: SizedBox(
        height: 245,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'flower-image-${product.id}',
              child: Image.network(
                product.image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.ivory,
                  child: const Icon(
                    Icons.local_florist_rounded,
                    color: AppColors.pink,
                    size: 65,
                  ),
                ),
              ),
            ),

            AnimatedBuilder(
              animation: _imageController,
              builder: (context, child) {
                final value = _imageController.value;

                return Positioned(
                  right: -20 + (value * 18),
                  top: 30 + (value * 15),
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: value * 0.12,
                      child: Icon(
                        Icons.local_florist_rounded,
                        size: 125,
                        color: Colors.white.withOpacity(0.13),
                      ),
                    ),
                  ),
                );
              },
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 110,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.43),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            Positioned(
              left: 19,
              bottom: 17,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.spa_rounded,
                      size: 14,
                      color: AppColors.pinkDark,
                    ),
                    const SizedBox(width: 6),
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

            Positioned(
              right: 14,
              top: 14,
              child: Material(
                color: Colors.white.withOpacity(0.94),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.text,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingAndStock() {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3DF),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_rounded,
                size: 16,
                color: Color(0xFFD89B32),
              ),
              const SizedBox(width: 5),
              Text(
                product.rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: AppColors.pinkLight.withOpacity(0.6),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 15,
                color: AppColors.pinkDark,
              ),
              const SizedBox(width: 6),
              Text(
                'Stok ${product.stock}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.pinkDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(23, 22, 23, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _reveal(
            start: 0.12,
            end: 0.43,
            offset: const Offset(-18, 12),
            child: const Text(
              'FLOWERS, WITH LOVE',
              style: TextStyle(
                color: AppColors.roseGold,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          ),

          const SizedBox(height: 9),

          _reveal(
            start: 0.19,
            end: 0.52,
            child: Text(
              product.name,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 25,
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -0.7,
              ),
            ),
          ),

          const SizedBox(height: 13),

          _reveal(
            start: 0.26,
            end: 0.58,
            child: _buildRatingAndStock(),
          ),

          const SizedBox(height: 20),

          _reveal(
            start: 0.34,
            end: 0.65,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Colors.white,
                    Color(0xFFFFF6F5),
                  ],
                ),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'HARGA PRODUK',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatRupiah(product.price),
                    style: const TextStyle(
                      color: AppColors.pinkDark,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 21),

          _reveal(
            start: 0.43,
            end: 0.73,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tentang Bunga Ini',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  product.description.isEmpty
                      ? 'Bunga pilihan yang dirangkai dengan penuh perhatian untuk menemani momen spesialmu.'
                      : product.description,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.8,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          _reveal(
            start: 0.52,
            end: 0.82,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.pinkLight.withOpacity(0.48),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    color: AppColors.pinkDark,
                    size: 23,
                  ),
                  SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'Dikemas dengan penuh perhatian agar bunga tetap cantik saat diterima.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          _reveal(
            start: 0.62,
            end: 0.91,
            child: OutlinedButton.icon(
              onPressed: _openCustomBouquet,
              icon: const Icon(Icons.auto_awesome_rounded, size: 17),
              label: const Text(
                'Ingin Buket yang Lebih Personal?',
                style: TextStyle(fontSize: 11),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.pinkDark,
                side: const BorderSide(color: AppColors.pink),
                minimumSize: const Size(double.infinity, 45),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchaseButton() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 17),
        child: SizedBox(
          height: 51,
          width: double.infinity,
          child: FilledButton(
            onPressed: _adding ? null : _addProduct,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.pinkDark,
              disabledBackgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 0,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, animation) {
                return ScaleTransition(
                  scale: animation,
                  child: FadeTransition(
                    opacity: animation,
                    child: child,
                  ),
                );
              },
              child: _adding
                  ? const Row(
                      key: ValueKey('success'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_rounded, size: 19),
                        SizedBox(width: 9),
                        Text(
                          'Berhasil Ditambahkan',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                  : const Row(
                      key: ValueKey('add'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_bag_outlined, size: 19),
                        SizedBox(width: 9),
                        Text(
                          'Tambah ke Keranjang',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final maxHeight = screenSize.height * 0.88;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: 510,
            maxHeight: maxHeight,
          ),
          margin: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(27),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.16),
                blurRadius: 40,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildImage(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: _buildContent(),
                ),
              ),
              _buildPurchaseButton(),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showProductDetailPopup({
  required BuildContext context,
  required FlowerProduct product,
  required VoidCallback onAddToCart,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup detail produk',
    barrierColor: Colors.black.withOpacity(0.42),
    transitionDuration: const Duration(milliseconds: 480),
    pageBuilder: (context, animation, secondaryAnimation) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: ProductDetailPopup(
          product: product,
          onAddToCart: onAddToCart,
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: 0.88,
            end: 1,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutBack,
            ),
          ),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.045),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}
