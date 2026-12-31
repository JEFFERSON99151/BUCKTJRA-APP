import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/product.dart';
import 'product_image.dart';

class ProductColorShowcase extends StatefulWidget {
  const ProductColorShowcase({
    super.key,
    required this.product,
    required this.variant,
    this.previousVariant,
  });

  final Product product;
  final ProductVariant variant;
  final ProductVariant? previousVariant;

  @override
  State<ProductColorShowcase> createState() => _ProductColorShowcaseState();
}

class _ProductColorShowcaseState extends State<ProductColorShowcase>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _dragRotation = 0;
  Timer? _returnTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
    _returnTimer = Timer(const Duration(milliseconds: 2450), _returnToPurchase);
  }

  void _returnToPurchase() {
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _returnTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previousColor = widget.previousVariant?.color ?? widget.variant.color;

    return Material(
      color: const Color(0xFF000000),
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
                    final t = Curves.easeInOutCubic.transform(_controller.value);
                    final color = Color.lerp(previousColor, widget.variant.color, t)!;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            color.withValues(alpha: 0.25),
                            const Color(0xFF000000),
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
                  final color = Color.lerp(previousColor, widget.variant.color, t)!;
                  final rotation = (t * 1.35) + _dragRotation;
                  final tilt = 0.10 * (1 - t) + 0.025 * _dragRotation;
                  final floatY = -10 * (0.5 - (t - 0.5).abs());
                  return Transform.translate(
                    offset: Offset(0, floatY),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0017)
                        ..rotateY(rotation)
                        ..rotateX(tilt),
                      child: Container(
                        width: MediaQuery.sizeOf(context).width * 0.78,
                        height: MediaQuery.sizeOf(context).width * 0.78,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.32),
                              blurRadius: 58,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: ProductImage(
                          product: widget.product,
                          tint: color,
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
                  tooltip: 'Voltar à compra',
                  onPressed: _returnToPurchase,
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
                    const SizedBox(height: 8),
                    const Text(
                      'Retornando à compra…',
                      style: TextStyle(color: Colors.white38, fontSize: 10),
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
