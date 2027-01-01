import 'package:flutter/material.dart';

import '../../../core/models/product.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.product,
    this.width,
    this.height,
    this.tint,
    this.showDiscount = false,
    this.borderRadius = 18,
  });

  final Product product;
  final double? width;
  final double? height;
  final Color? tint;
  final bool showDiscount;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          product.icon,
          size: 58,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (product.imageAsset.isNotEmpty)
              ColorFiltered(
                colorFilter: tint == null
                    ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                    : ColorFilter.mode(tint!, BlendMode.color),
                child: Image.asset(
                  product.imageAsset,
                  fit: BoxFit.cover,
                  cacheWidth: 600,
                  cacheHeight: 600,
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                    if (wasSynchronouslyLoaded) return child;
                    return AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOut,
                      child: child,
                    );
                  },
                  errorBuilder: (_, __, ___) => fallback,
                ),
              )
            else
              fallback,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.55, 1],
                  colors: [Colors.transparent, Color(0x44000000)],
                ),
              ),
            ),
            if (showDiscount && product.discountPercent > 0)
              Positioned(
                top: 10,
                left: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6AD55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: Text(
                      '-${product.discountPercent}% OFF',
                      style: const TextStyle(
                        color: Color(0xFF17130B),
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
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
}
