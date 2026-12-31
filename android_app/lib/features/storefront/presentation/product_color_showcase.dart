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
    with TickerProviderStateMixin {
  late final AnimationController _transitionController;
  late final AnimationController _motionController;
  ui.FragmentShader? _productShader;
  double _dragRotation = 0;
  bool _shaderLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..forward();
    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    )..repeat(reverse: true);
    _loadShader();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/holographic_metallic.frag',
      );
      if (!mounted) return;
      setState(() => _productShader = program.fragmentShader());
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

  Widget _metallicLayer({
    required Widget child,
    required Color previousColor,
    required Color nextColor,
    required double progress,
    required double time,
    required double tilt,
  }) {
    final shader = _productShader;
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
    _productShader?.dispose();
    _transitionController.dispose();
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previousColor =
        widget.previousVariant?.color ?? widget.variant.color;
    final nextColor = widget.variant.color;
    final productSize = MediaQuery.sizeOf(context).width * 0.80;

    return Material(
      color: const Color(0xFF000000),
      child: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (details) {
            setState(() {
              _dragRotation =
                  (_dragRotation + details.delta.dx * 0.008).clamp(-0.65, 0.65);
            });
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(
                child: ColoredBox(color: Color(0xFF000000)),
              ),
              AnimatedBuilder(
                animation: Listenable.merge([
                  _transitionController,
                  _motionController,
                ]),
                builder: (context, _) {
                  final transition = Curves.easeInOutCubic.transform(
                    _transitionController.value,
                  );
                  final motion = Curves.easeInOutCubic.transform(
                    _motionController.value,
                  );
                  final time =
                      (_motionController.lastElapsedDuration?.inMicroseconds ??
                              0) /
                          1000000;
                  final color = Color.lerp(
                    previousColor,
                    nextColor,
                    transition,
                  )!;
                  final rotation = (motion - 0.5) * 0.72 + _dragRotation;
                  final tilt = 0.045 + (motion * 0.035);

                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: MediaQuery.sizeOf(context).height * 0.59,
                        child: CustomPaint(
                          size: Size(productSize * 1.12, 92),
                          painter: _HolographicFloorPainter(
                            color: color,
                            time: time,
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: Offset(0, -12 - motion * 13),
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0018)
                            ..rotateY(rotation)
                            ..rotateX(tilt),
                          child: SizedBox(
                            width: productSize,
                            height: productSize,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Transform.translate(
                                  offset: const Offset(0, 9),
                                  child: Opacity(
                                    opacity: 0.30,
                                    child: ColorFiltered(
                                      colorFilter: ColorFilter.mode(
                                        color.withValues(alpha: 0.72),
                                        BlendMode.srcATop,
                                      ),
                                      child: ProductImage(
                                        product: widget.product,
                                        borderRadius: 0,
                                      ),
                                    ),
                                  ),
                                ),
                                Transform.translate(
                                  offset: Offset(
                                    -3.5 + motion * 2,
                                    -2.5,
                                  ),
                                  child: ColorFiltered(
                                    colorFilter: ColorFilter.mode(
                                      color.withValues(alpha: 0.22),
                                      BlendMode.screen,
                                    ),
                                    child: ProductImage(
                                      product: widget.product,
                                      borderRadius: 0,
                                    ),
                                  ),
                                ),
                                _metallicLayer(
                                  previousColor: previousColor,
                                  nextColor: nextColor,
                                  progress: transition,
                                  time: time,
                                  tilt: _dragRotation,
                                  child: ProductImage(
                                    product: widget.product,
                                    tint: color,
                                    borderRadius: 0,
                                  ),
                                ),
                                IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: RadialGradient(
                                        center: const Alignment(-0.22, -0.30),
                                        radius: 0.82,
                                        colors: [
                                          Colors.white.withValues(alpha: 0.10),
                                          color.withValues(alpha: 0.10),
                                          Colors.transparent,
                                        ],
                                        stops: const [0, 0.38, 1],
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
                  );
                },
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IconButton(
                  tooltip: 'Voltar à compra',
                  onPressed: _returnToPurchase,
                  color: Colors.white70,
                  icon: const Icon(Icons.close),
                ),
              ),
              Positioned(
                bottom: 34,
                left: 22,
                right: 22,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.product.name.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white54,
                        letterSpacing: 2.2,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 9),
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
                    const SizedBox(height: 14),
                    const Text(
                      'DESLIZE PARA GIRAR',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 9,
                        letterSpacing: 2,
                      ),
                    ),
                    if (_shaderLoadFailed)
                      const Padding(
                        padding: EdgeInsets.only(top: 7),
                        child: Text(
                          'Modo de iluminação compatível',
                          style: TextStyle(
                            color: Colors.white24,
                            fontSize: 9,
                          ),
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

class _HolographicFloorPainter extends CustomPainter {
  const _HolographicFloorPainter({
    required this.color,
    required this.time,
  });

  final Color color;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.48);
    final pulse = 0.88 + (0.12 * (0.5 + 0.5 * ui.lerpDouble(
      -1,
      1,
      (time * 0.45) % 1,
    )!));
    final rect = Rect.fromCenter(
      center: center,
      width: size.width * pulse,
      height: size.height * 0.52,
    );

    final glow = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 19);
    canvas.drawOval(rect.inflate(8), glow);

    final outer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = ui.Gradient.linear(
        Offset(rect.left, center.dy),
        Offset(rect.right, center.dy),
        [
          color.withValues(alpha: 0),
          color.withValues(alpha: 0.72),
          Colors.white.withValues(alpha: 0.24),
          color.withValues(alpha: 0),
        ],
        const [0, 0.36, 0.52, 1],
      );
    canvas.drawOval(rect, outer);

    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65
      ..color = color.withValues(alpha: 0.22);
    canvas.drawOval(rect.deflate(8), inner);
  }

  @override
  bool shouldRepaint(covariant _HolographicFloorPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.time != time;
  }
}
