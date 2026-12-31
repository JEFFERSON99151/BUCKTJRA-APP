import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/product.dart';
import 'product_image.dart';

class ProductColorShowcase extends StatefulWidget {
  const ProductColorShowcase({
    super.key,
    required this.product,
    required this.variant,
  });

  final Product product;
  final ProductVariant variant;

  @override
  State<ProductColorShowcase> createState() => _ProductColorShowcaseState();
}

class _ProductColorShowcaseState extends State<ProductColorShowcase>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _dragRotation = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
    Timer(const Duration(milliseconds: 1900), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      child: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (details) {
            setState(() => _dragRotation += details.delta.dx * 0.008);
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final pulse = 0.16 + (_controller.value * 0.14);
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            widget.variant.color.withValues(alpha: pulse),
                            Colors.black,
                          ],
                          stops: const [0, 1],
                        ),
                      ),
                    );
                  },
                ),
              ),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = Curves.easeInOutCubic.transform(_controller.value);
                  final y = (t * 1.25) + _dragRotation;
                  final x = 0.10 * (1 - t) + 0.025 * _dragRotation;
                  final floatY = -10 * (0.5 - (t - 0.5).abs());
                  return Transform.translate(
                    offset: Offset(0, floatY),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0014)
                        ..rotateY(y)
                        ..rotateX(x),
                      child: Container(
                        width: MediaQuery.sizeOf(context).width * 0.78,
                        height: MediaQuery.sizeOf(context).width * 0.78,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: widget.variant.color.withValues(alpha: 0.30),
                              blurRadius: 55,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: ProductImage(
                          product: widget.product,
                          tint: widget.variant.color,
                          borderRadius: 32,
                        ),
                      ),
                    ),
                  );
                },
              ),
              Positioned(
                top: 22,
                right: 18,
                child: IconButton(
                  tooltip: 'Fechar showcase',
                  onPressed: () => Navigator.of(context).maybePop(),
                  color: Colors.white70,
                  icon: const Icon(Icons.close),
                ),
              ),
              Positioned(
                bottom: 42,
                left: 24,
                right: 24,
                child: Column(
                  children: [
                    Text(
                      widget.product.name.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        letterSpacing: 2.2,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.variant.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'DESLIZE PARA GIRAR',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 9,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
