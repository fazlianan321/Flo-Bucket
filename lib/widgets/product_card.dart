
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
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
    with TickerProviderStateMixin {
  bool _isHovered = false;
  bool _isPressed = false;
  bool _isAdding = false;

  Offset _pointer = Offset.zero;

  late final AnimationController _tiltController;
  late final AnimationController _favoriteController;

  Animation<Offset>? _tiltAnimation;
  Offset _currentTilt = Offset.zero;

  Timer? _cartResetTimer;

  @override
  void initState() {
    super.initState();

    _tiltController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );

    _favoriteController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void dispose() {
    _cartResetTimer?.cancel();
    _tiltController.dispose();
    _favoriteController.dispose();
    super.dispose();
  }

  // ============================================================
  // COMMIT 1 — INTERACTIVE 3D TILT
  // ============================================================

  void _updatePointer(
    PointerEvent event,
    Size size,
  ) {
    if (size.width <= 0 || size.height <= 0) return;

    final dx = (event.localPosition.dx / size.width) - 0.5;
    final dy = (event.localPosition.dy / size.height) - 0.5;

    final target = Offset(
      -dy * 0.075,
      dx * 0.085,
    );

    _animateTilt(target);

    setState(() {
      _pointer = event.localPosition;
    });
  }

  void _animateTilt(Offset target) {
    final current = _tiltAnimation?.value ?? _currentTilt;

    _tiltAnimation = Tween<Offset>(
      begin: current,
      end: target,
    ).animate(
      CurvedAnimation(
        parent: _tiltController,
        curve: Curves.easeOutCubic,
      ),
    );

    _tiltController.forward(from: 0);
  }

  void _onHoverEnter(PointerEnterEvent event) {
    setState(() {
      _isHovered = true;
    });
  }

  void _onHoverExit(PointerExitEvent event) {
    setState(() {
      _isHovered = false;
      _pointer = Offset.zero;
    });

    _animateTilt(Offset.zero);
  }

  // ============================================================
  // COMMIT 2 — FAVORITE ANIMATION
  // ============================================================

  void _toggleFavorite() {
    _favoriteController.forward(from: 0);
    widget.onFavorite();
  }

  Widget _buildFavoriteButton() {
    return Material(
      color: Colors.white.withOpacity(0.96),
      shape: const CircleBorder(),
      elevation: _isHovered ? 5 : 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _toggleFavorite,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: AnimatedBuilder(
            animation: _favoriteController,
            builder: (context, child) {
              final progress = _favoriteController.value;
              final bounce = _favoriteController.isAnimating
                  ? 1 + (math.sin(progress * math.pi) * 0.35)
                  : 1.0;

              return Transform.scale(
                scale: bounce,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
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
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMIT 3 — PRODUCT IMAGE
  // ============================================================

  Widget _buildProductImage() {
    final product = widget.product;

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: AnimatedScale(
            scale: _isHovered ? 1.12 : 1,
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
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.pinkDark,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppColors.ivory,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.local_florist_rounded,
                      size: 48,
                      color: AppColors.pink,
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        // Gradient image.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 85,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.32),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Category.
        Positioned(
          left: 11,
          bottom: 11,
          child: AnimatedSlide(
            offset: _isHovered
                ? const Offset(0, -0.08)
                : Offset.zero,
            duration: const Duration(milliseconds: 250),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 135),
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.96),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                product.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.pinkDark,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),

        // Favorite.
        Positioned(
          top: 11,
          right: 11,
          child: _buildFavoriteButton(),
        ),

        // Subtle hover highlight following pointer.
        if (_isHovered)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(
                      (_pointer.dx / 150) - 1,
                      (_pointer.dy / 150) - 1,
                    ),
                    radius: 1.15,
                    colors: [
                      Colors.white.withOpacity(0.19),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // COMMIT 4 — PRODUCT INFORMATION
  // ============================================================

  Widget _buildProductInformation() {
    final product = widget.product;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            style: TextStyle(
              color: _isHovered
                  ? AppColors.pinkDark
                  : AppColors.text,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
            child: Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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
              const SizedBox(width: 4),
              Text(
                product.rating.toStringAsFixed(1),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 7),
              Container(
                width: 3,
                height: 3,
                decoration: const BoxDecoration(
                  color: AppColors.textLight,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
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

          const Text(
            'HARGA',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 8,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),

          const SizedBox(height: 3),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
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
  // COMMIT 5 — CART BUTTON
  // ============================================================

  void _addToCart() {
    if (_isAdding) return;

    setState(() {
      _isAdding = true;
    });

    _cartResetTimer?.cancel();

    widget.onAddToCart();

    _cartResetTimer = Timer(
      const Duration(milliseconds: 1200),
      () {
        if (!mounted) return;

        setState(() {
          _isAdding = false;
        });
      },
    );
  }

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
                    color: AppColors.green.withOpacity(0.2),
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
            duration: const Duration(milliseconds: 280),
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
                      Icon(Icons.check_circle_rounded, size: 15),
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
                      Icon(Icons.shopping_bag_outlined, size: 15),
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
  // COMMIT 6 — MAIN INTERACTIVE CARD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth,
          constraints.maxHeight,
        );

        return MouseRegion(
          onEnter: _onHoverEnter,
          onExit: _onHoverExit,
          onHover: (event) {
            _updatePointer(event, size);
          },
          child: AnimatedBuilder(
            animation: _tiltController,
            builder: (context, child) {
              final tilt = _tiltAnimation?.value ?? Offset.zero;

              final matrix = Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateX(tilt.dx)
                ..rotateY(tilt.dy);

              return Transform(
                alignment: FractionalOffset.center,
                transform: matrix,
                child: AnimatedScale(
                  scale: _isPressed
                      ? 0.975
                      : (_isHovered ? 1.025 : 1),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: _isHovered
                            ? AppColors.pink.withOpacity(0.45)
                            : AppColors.divider,
                        width: _isHovered ? 1.2 : 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.pinkDark.withOpacity(
                            _isHovered ? 0.17 : 0.06,
                          ),
                          blurRadius: _isHovered ? 30 : 17,
                          spreadRadius: _isHovered ? 1 : 0,
                          offset: Offset(
                            0,
                            _isHovered ? 15 : 7,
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
                          setState(() {
                            _isPressed = pressed;
                          });
                        },
                        splashColor:
                            AppColors.pinkLight.withOpacity(0.5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildProductImage(),
                            ),
                            Expanded(
                              flex: 5,
                              child: _buildProductInformation(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
