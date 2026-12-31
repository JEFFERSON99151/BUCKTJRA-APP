import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../storefront/presentation/storefront_pages.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _scaleController;
  late final AnimationController _fadeController;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
    _scaleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
    _scale = CurvedAnimation(parent: _scaleController, curve: Curves.easeOutBack);
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 720));
    _fade = CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut);
    _openStoreAfterFourSeconds();
  }

  Future<void> _openStoreAfterFourSeconds() async {
    await Future<void>.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() => _leaving = true);
    await _fadeController.forward();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 1),
        pageBuilder: (_, __, ___) => const StoreShell(),
      ),
    );
  }

  @override
  void dispose() {
    _orbitController.dispose();
    _scaleController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05070D),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.18),
                radius: 0.95,
                colors: [Color(0xFF0B132B), Color(0xFF080D1B), Color(0xFF05070D)],
                stops: [0, 0.56, 1],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _orbitController,
            builder: (context, _) => CustomPaint(
              painter: _OrbitalPainter(progress: _orbitController.value),
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: ReverseAnimation(_fade),
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 166,
                      height: 166,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(42),
                        border: Border.all(color: const Color(0x6600F5D4)),
                        boxShadow: const [
                          BoxShadow(color: Color(0x3300F5D4), blurRadius: 42, spreadRadius: 4),
                          BoxShadow(color: Color(0x33FFD36B), blurRadius: 28, spreadRadius: 1),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(31),
                        child: Image.asset(
                          'assets/images/logo_bucktjra.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.hexagon, color: Color(0xFFFFD36B), size: 96),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    const Text(
                      'BUCKTJRA APP',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.1,
                        shadows: [Shadow(color: Color(0x9900F5D4), blurRadius: 18)],
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'TECNOLOGIA • ESTILO • INOVAÇÃO',
                      style: TextStyle(color: Color(0x99FFFFFF), fontSize: 9, letterSpacing: 2.0),
                    ),
                    const SizedBox(height: 36),
                    SizedBox(
                      width: 176,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: const LinearProgressIndicator(
                          minHeight: 3,
                          backgroundColor: Color(0x332FFFFFF),
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00F5D4)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('INICIALIZANDO SISTEMA', style: TextStyle(color: Color(0x88FFFFFF), fontSize: 9, letterSpacing: 2)),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 34,
            child: Text(
              'Desenvolvido por Jefferson Rhuan de Andrade',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 12, letterSpacing: 0.2),
            ),
          ),
          if (_leaving)
            FadeTransition(
              opacity: _fade,
              child: const ColoredBox(color: Color(0xFF05070D)),
            ),
        ],
      ),
    );
  }
}

class _OrbitalPainter extends CustomPainter {
  const _OrbitalPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 20);
    final base = math.min(size.width, size.height);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x2200F5D4);
    for (var index = 0; index < 3; index++) {
      final radius = base * (0.30 + index * 0.105);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(progress * math.pi * 2 * (index.isEven ? 1 : -1) + index * 0.7);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: radius * 2, height: radius * 0.62), paint);
      final dotPaint = Paint()..color = index.isEven ? const Color(0x7700F5D4) : const Color(0x77FFD36B);
      canvas.drawCircle(Offset(radius, 0), 2.2 + index * 0.5, dotPaint);
      canvas.restore();
    }
    final particlePaint = Paint()..color = const Color(0x44FFFFFF);
    for (var index = 0; index < 24; index++) {
      final angle = index * 2.399 + progress * math.pi * 2;
      final radius = base * (0.18 + (index % 5) * 0.075);
      final point = Offset(center.dx + math.cos(angle) * radius, center.dy + math.sin(angle) * radius * 0.7);
      canvas.drawCircle(point, index % 4 == 0 ? 1.7 : 0.8, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitalPainter oldDelegate) => oldDelegate.progress != progress;
}
