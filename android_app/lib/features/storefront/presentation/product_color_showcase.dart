import 'dart:async';
import 'dart:ui' as ui;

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
  ui.FragmentProgram? _fragmentProgram;
  ui.FragmentShader? _productShader;
  ui.FragmentShader? _auraShader;
  bool _shaderLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
    _loadShader();
    _returnTimer = Timer(const Duration(milliseconds: 2450), _returnToPurchase);
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/holographic_metallic.frag',
      );
      if (!mounted) {
        program.dispose();
        return;
      }
      final productShader = program.fragmentShader();
      final auraShader = program.fragmentShader();
      setState(() {
        _fragmentProgram = program;
        _productShader = productShader;
        _auraShader = auraShader;
      });
    } catch (_) {
      if (mounted) setState(() => _shaderLoadFailed = true);
    }
  }

  void _returnToPurchase() {
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  double _channel(Color color, int channel) {
    switch (channel) {
      case 0:
        return color.r;
      case 1:
        return color.g;
      case 2:
        return color.b;
      default:
        return color.a;
    }
  }

  void _configureShader(
    ui.FragmentShader shader,
    Size size,
    Color previousColor,
    Color nextColor,
    double progress,
    double time,
    double tilt,
  ) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time)
      ..setFloat(3, progress)
      ..setFloat(4, _channel(previousColor, 0))
      ..setFloat(5, _channel(previousColor, 1))
      ..setFloat(6, _channel(previousColor, 2))
      ..setFloat(7, _channel(previousColor, 3))
      ..setFloat(8, _channel(nextColor, 0))
      ..setFloat(9, _channel(nextColor, 1))
      ..setFloat(10, _channel(nextColor, 2))
      ..setFloat(11, _channel(nextColor, 3))
      ..setFloat(12, tilt);
  }

  Widget _shaderOverlay({
    required ui.FragmentShader? shader,
    required Widget child,
    required Color previousColor,
    required Color nextColor,
    required double progress,
    required double time,
    required double tilt,
  }) {
    if (shader == null) return child;
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) {
        _configureShader(
          shader,
          bounds.size,
          previousColor,
          nextColor,
          progress,
          time,
          tilt,
        );
        return shader;
      },
      child: child,
    );
  }

  @override
  void dispose() {
    _returnTimer?.cancel();
    _productShader?.dispose();
    _auraShader?.dispose();
    _fragmentProgram?.dispose();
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
                    final time = (_controller.lastElapsedDuration?.inMicroseconds ?? 0) / 1000000;
                    final color = Color.lerp(previousColor, widget.variant.color, t)!;
                    final aura = DecoratedBox(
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
                    return _shaderOverlay(
                      shader: _auraShader,
                      child: aura,
                      previousColor: previousColor,
                      nextColor: widget.variant.color,
                      progress: t,
                      time: time,
                      tilt: _dragRotation,
                    );
                  },
                ),
              ),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = Curves.easeInOutCubic.transform(_controller.value);
                  final time = (_controller.lastElapsedDuration?.inMicroseconds ?? 0) / 1000000;
                  final color = Color.lerp(previousColor, widget.variant.color, t)!;
                  final rotation = (t * 1.35) + _dragRotation;
                  final tilt = 0.10 * (1 - t) + 0.025 * _dragRotation;
                  final floatY = -10 * (0.5 - (t - 0.5).abs());
                  final product = Container(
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
                  );
                  return Transform.translate(
                    offset: Offset(0, floatY),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0017)
                        ..rotateY(rotation)
                        ..rotateX(tilt),
                      child: _shaderOverlay(
                        shader: _productShader,
                        child: product,
                        previousColor: previousColor,
                        nextColor: widget.variant.color,
                        progress: t,
                        time: time,
                        tilt: _dragRotation,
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
                    if (_shaderLoadFailed)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Renderização compatível ativada',
                          style: TextStyle(color: Colors.white24, fontSize: 9),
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
