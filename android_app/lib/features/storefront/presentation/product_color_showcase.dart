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
  ui.ImageInfo? _productImageInfo;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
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
      duration: const Duration(seconds: 12),
    )..repeat();
    _loadShader();
    _resolveProductImage();
  }

  @override
  void didUpdateWidget(covariant ProductColorShowcase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.imageAsset != widget.product.imageAsset) {
      _releaseProductImage();
      _resolveProductImage();
    }
    if (oldWidget.variant != widget.variant ||
        oldWidget.previousVariant != widget.previousVariant) {
      _transitionController
        ..reset()
        ..forward();
    }
  }

  void _resolveProductImage() {
    if (widget.product.imageAsset.isEmpty) return;
    final stream = AssetImage(widget.product.imageAsset).resolve(
      createLocalImageConfiguration(context),
    );
    final listener = ImageStreamListener((info, synchronousCall) {
      if (!mounted) {
        info.dispose();
        return;
      }
      final previous = _productImage;
      setState(() => _productImage = info.image);
      previous?.dispose();
    }, onError: (Object error, StackTrace? stackTrace) {
      if (mounted) setState(() => _shaderLoadFailed = true);
    });
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  void _releaseProductImage() {
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    _imageStream = null;
    _imageListener = null;
    _productImage?.dispose();
    _productImage = null;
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
      setState(() => _productShader = program.fragmentShader());
      program.dispose();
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
    ui.Image image,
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
      ..setFloat(12, tilt)
      ..setImageSampler(0, image);
  }

  Widget _metallicProduct({
    required Size size,
    required Color previousColor,
    required Color nextColor,
    required double progress,
    required double time,
    required double tilt,
  }) {
    final shader = _productShader;
    final image = _productImageInfo?.image;
    if (shader == null || image == null) {
      return ProductImage(
        product: widget.product,
        borderRadius: 0,
      );
    }
    return CustomPaint(
      size: size,
      painter: _ProductShaderPainter(
        shader: shader,
        image: image,
        previousColor: previousColor,
        nextColor: nextColor,
        progress: progress,
        time: time,
        tilt: tilt,
      ),
    );
  }

  @override
  void dispose() {
    _releaseProductImage();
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
    final screen = MediaQuery.sizeOf(context);
    final productSize = screen.width * 0.80;

    return Material(
      color: const Color(0xFF060911),
      child: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (details) {
            setState(() {
              _dragRotation =
                  (_dragRotation + details.delta.dx * 0.008).clamp(-1.4, 1.4);
            });
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.18),
                      radius: 1.08,
                      colors: [
                        Color(0xFF101828),
                        Color(0xFF0D1B2A),
                        Color(0xFF060911),
                      ],
                      stops: [0, 0.52, 1],
                    ),
                  ),
                ),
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
                  final time =
                      (_motionController.lastElapsedDuration?.inMicroseconds ??
                              0) /
                          1000000;
                  final motion = _motionController.value;
                  final float = 0.5 + 0.5 * ui.lerpDouble(
                    -1,
                    1,
                    (motion * 2) % 1,
                  )!;
                  final color = Color.lerp(
                    previousColor,
                    nextColor,
                    transition,
                  )!;
                  final rotation = (motion * 0.62) + _dragRotation;
                  final tilt = 0.025 + (float * 0.018);

                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: screen.height * 0.59,
                        child: CustomPaint(
                          size: Size(productSize * 1.18, 104),
                          painter: _HolographicFloorPainter(
                            color: color,
                            time: time,
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: Offset(0, -12 - float * 12),
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.00125)
                            ..rotateY(rotation)
                            ..rotateX(tilt),
                          child: SizedBox(
                            width: productSize,
                            height: productSize,
                            child: _metallicProduct(
                              size: Size(productSize, productSize),
                              previousColor: previousColor,
                              nextColor: nextColor,
                              progress: transition,
                              time: time,
                              tilt: _dragRotation,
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
                          'Pré-visualização compatível ativada',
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

class _ProductShaderPainter extends CustomPainter {
  const _ProductShaderPainter({
    required this.shader,
    required this.image,
    required this.previousColor,
    required this.nextColor,
    required this.progress,
    required this.time,
    required this.tilt,
  });

  final ui.FragmentShader shader;
  final ui.Image image;
  final Color previousColor;
  final Color nextColor;
  final double progress;
  final double time;
  final double tilt;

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

  @override
  void paint(Canvas canvas, Size size) {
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
      ..setFloat(12, tilt)
      ..setImageSampler(0, image);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..isAntiAlias = true
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(covariant _ProductShaderPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.previousColor != previousColor ||
        oldDelegate.nextColor != nextColor ||
        oldDelegate.progress != progress ||
        oldDelegate.time != time ||
        oldDelegate.tilt != tilt;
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
    final pulse = 0.94 + 0.06 * (0.5 + 0.5 * ui.lerpDouble(
      -1,
      1,
      (time * 0.42) % 1,
    )!);
    final center = Offset(size.width / 2, size.height * 0.48);
    final rect = Rect.fromCenter(
      center: center,
      width: size.width * pulse,
      height: size.height * 0.48,
    );

    canvas.drawOval(
      rect.inflate(10),
      Paint()
        ..color = color.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = ui.Gradient.linear(
          Offset(rect.left, center.dy),
          Offset(rect.right, center.dy),
          [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0.86),
            Colors.white.withValues(alpha: 0.32),
            color.withValues(alpha: 0),
          ],
          const [0, 0.36, 0.52, 1],
        ),
    );
    canvas.drawOval(
      rect.deflate(9),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = color.withValues(alpha: 0.32),
    );
  }

  @override
  bool shouldRepaint(covariant _HolographicFloorPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.time != time;
  }
}
