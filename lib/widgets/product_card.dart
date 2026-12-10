
import 'dart:async';

import 'package:flutter/material.dart';

import '../models/flower_product.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

class ProductCard extends StatefulWidget {
  final FlowerProduct product;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onAddToCart;

  const ProductCard({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
    required this.onAddToCart,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  // ============================================================
  // COMMIT 1 — STATE & ANIMATION
  // ============================================================

  bool _isPressed = false;
  bool _isHovered = false;
  bool _isAdding = false;

  late final AnimationController _favoriteController;
  Timer? _cartResetTimer;

  @override
  void initState() {
    super.initState();

    _favoriteController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _cartResetTimer?.cancel();
    _favoriteController.dispose();
    super.dispose();
  }

  // ============================================================
  // COMMIT 2 — FAVORITE ANIMATION
  // ============================================================

  void _toggleFavorite() {
    _favoriteController.forward(from: 0);
    widget.onFavorite();
  }

  Widget _buildFavoriteIcon() {
    return AnimatedBuilder(
      animation: _favoriteController,
      builder: (context, child) {
        final progress = Curves.elasticOut.transform(
          _favoriteController.value,
        );

        final scale = _favoriteController.isAnimating
            ? 0.75 + (progress * 0.35)
            : 1.0;

        return Transform.scale(
          scale: scale,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 230),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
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
              widget.isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              key: ValueKey(widget.isFavorite),
              size: 19,
              color: widget.isFavorite
                  ? AppColors.pinkDark
                  : AppColors.text,
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // COMMIT 3 — ADD TO CART FEEDBACK
  // ============================================================

  void _addToCart() {
    if (_isAdding) return;

    setState(() {
      _isAdding = true;
    });

    _cartResetTimer?.cancel();

    try {
      widget.onAddToCart();
    } finally {
      _cartResetTimer = Timer(
        const Duration(milliseconds: 1100),
        () {
          if (!mounted) return;

          setState(() {
            _isAdding = false;
          });
        },
      );
    }
  }

  // ============================================================
  // COMMIT 4 — PRODUCT IMAGE
  // ============================================================

  Widget _buildProductImage(FlowerProduct product) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedScale(
          scale: _isHovered ? 1.055 : 1,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          child: Hero(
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
                        width: 27,
                        height: 27,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.pinkDark,
                          value: progress.expectedTotalBytes != null
                              ? progress.cumulativeBytesLoaded /
                                  progress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Preparing your bloom...',
                        style: TextStyle(
                          fontSize: 9,
                          color: AppColors.muted,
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.local_florist_rounded,
                        size: 43,
                        color: AppColors.pink.withValues(alpha: 0.7),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'FLO BUCKET',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),

        // Image gradient.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 75,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.27),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Category label.
        Positioned(
          left: 11,
          bottom: 11,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            constraints: const BoxConstraints(maxWidth: 135),
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              product.category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.pinkDark,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),

        // Favorite button.
        Positioned(
          top: 11,
          right: 11,
          child: Material(
            color: Colors.white.withValues(alpha: 0.97),
            shape: const CircleBorder(),
            elevation: _isHovered ? 5 : 2,
            shadowColor: AppColors.text.withValues(alpha: 0.12),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _toggleFavorite,
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: _buildFavoriteIcon(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // COMMIT 5 — PRODUCT INFORMATION
  // ============================================================

  Widget _buildProductInformation(FlowerProduct product) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),

          const SizedBox(height: 6),

          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                color: Color(0xFFE4AD54),
                size: 16,
              ),
              const SizedBox(width: 3),
              Text(
                product.rating.toStringAsFixed(1),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 3,
                height: 3,
                decoration: const BoxDecoration(
                  color: AppColors.textLight,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Pilihan favorit',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),

          const Spacer(),

          Text(
            'HARGA',
            style: TextStyle(
              color: AppColors.muted.withValues(alpha: 0.9),
              fontSize: 8,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),

          const SizedBox(height: 3),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.2),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Text(
              formatRupiah(product.price),
              key: ValueKey(product.price),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.pinkDark,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),

          const SizedBox(height: 9),

          _buildCartButton(),
        ],
      ),
    );
  }

  // ============================================================
  // COMMIT 6 — PREMIUM CART BUTTON
  // ============================================================

  Widget _buildCartButton() {
    return SizedBox(
      width: double.infinity,
      height: 36,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: _isAdding
              ? [
                  BoxShadow(
                    color: AppColors.green.withValues(alpha: 0.17),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: FilledButton(
          onPressed: _isAdding ? null : _addToCart,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.pinkDark,
            disabledBackgroundColor: AppColors.green,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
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
                        size: 15,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Ditambahkan',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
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
                        size: 15,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Tambah ke Keranjang',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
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
  // COMMIT 7 — MAIN PRODUCT CARD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return MouseRegion(
      onEnter: (_) {
        setState(() {
          _isHovered = true;
        });
      },
      onExit: (_) {
        setState(() {
          _isHovered = false;
        });
      },
      child: AnimatedScale(
        scale: _isPressed
            ? 0.975
            : (_isHovered ? 1.018 : 1),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: _isHovered
                  ? AppColors.pink.withValues(alpha: 0.35)
                  : AppColors.divider,
              width: _isHovered ? 1 : 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.pinkDark.withValues(
                  alpha: _isHovered ? 0.12 : 0.055,
                ),
                blurRadius: _isHovered ? 27 : 18,
                offset: Offset(
                  0,
                  _isHovered ? 12 : 7,
                ),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(23),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (pressed) {
                if (!mounted) return;

                setState(() {
                  _isPressed = pressed;
                });
              },
              splashColor:
                  AppColors.pinkLight.withValues(alpha: 0.55),
              highlightColor:
                  AppColors.pinkLight.withValues(alpha: 0.2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _buildProductImage(product),
                  ),
                  Expanded(
                    flex: 5,
                    child: _buildProductInformation(product),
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
