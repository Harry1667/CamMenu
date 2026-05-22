
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../providers/app_provider.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/config_service.dart';

import 'package:flutter/services.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _scanController;
  late final AnimationController _rotateController;
  int _messageIndex = 0;

  static List<String> _messagesFor(AppLocalizations l10n) => [
        l10n.processingScanning,
        l10n.processingRecognizing,
        l10n.processingTranslating,
        l10n.processingAlmostDone,
      ];

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('ProcessingScreen');
    HapticFeedback.mediumImpact();

    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    // Cycle through status messages every 2s.
    // We use a constant length (4) instead of reading from a localized list
    // here so we don't need a BuildContext at init time.
    const messagesCount = 4;
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return false;
      setState(() => _messageIndex = (_messageIndex + 1) % messagesCount);
      return true;
    });

    _triggerAdIfNeeded();
  }

  @override
  void dispose() {
    _scanController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  Future<void> _triggerAdIfNeeded() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final adsEnabled = ConfigService().adsEnabled;
      if (!adsEnabled) return;
      final isPro = context.read<AppProvider>().isPro;
      if (!isPro) AdService().showInterstitial();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final ringSize = math.min(size.width * 0.55, 240.0);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Soft radial background glow
          Center(
            child: Container(
              width: ringSize * 1.8,
              height: ringSize * 1.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: isDark
                      ? [AppColors.brandPrimary.withValues(alpha: 0.18), Colors.transparent]
                      : [AppColors.brandAccent.withValues(alpha: 0.35), Colors.transparent],
                ),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
             .scale(duration: 3.seconds, begin: const Offset(0.85, 0.85), end: const Offset(1.15, 1.15)),
          ),

          // Main content
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Scanning ring + icon
              SizedBox(
                width: ringSize,
                height: ringSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Rotating dashed ring
                    AnimatedBuilder(
                      animation: _rotateController,
                      builder: (_, __) => Transform.rotate(
                        angle: _rotateController.value * 2 * math.pi,
                        child: CustomPaint(
                          size: Size(ringSize, ringSize),
                          painter: _DashedRingPainter(
                            color: AppColors.brandPrimary.withValues(alpha: 0.35),
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ),
                    // Counter-rotating inner ring
                    AnimatedBuilder(
                      animation: _rotateController,
                      builder: (_, __) => Transform.rotate(
                        angle: -_rotateController.value * 2 * math.pi * 0.6,
                        child: CustomPaint(
                          size: Size(ringSize * 0.75, ringSize * 0.75),
                          painter: _DashedRingPainter(
                            color: AppColors.brandAccent.withValues(alpha: 0.5),
                            strokeWidth: 1.5,
                            dashCount: 8,
                          ),
                        ),
                      ),
                    ),
                    // Scanning beam
                    AnimatedBuilder(
                      animation: _scanController,
                      builder: (_, __) {
                        final progress = _scanController.value;
                        final y = (progress * ringSize) - ringSize / 2;
                        return ClipOval(
                          child: SizedBox(
                            width: ringSize,
                            height: ringSize,
                            child: CustomPaint(
                              painter: _ScanLinePainter(
                                y: y + ringSize / 2,
                                height: ringSize,
                                color: AppColors.brandPrimary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    // Center icon
                    Container(
                      width: ringSize * 0.4,
                      height: ringSize * 0.4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brandPrimary.withValues(alpha: 0.2),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.restaurant_menu_rounded,
                        size: ringSize * 0.2,
                        color: AppColors.brandPrimary,
                      ),
                    ).animate(onPlay: (c) => c.repeat(reverse: true))
                     .scale(duration: 2.seconds, begin: const Offset(0.9, 0.9), end: const Offset(1.05, 1.05)),
                  ],
                ),
              ),

              SizedBox(height: ringSize * 0.2),

              // Title
              Text(
                AppLocalizations.of(context)!.analyzingMenu,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 16),

              // Cycling status message
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  _messagesFor(AppLocalizations.of(context)!)[_messageIndex],
                  key: ValueKey(_messageIndex),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).disabledColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Progress dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: i == _messageIndex ? 20 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i == _messageIndex
                          ? AppColors.brandPrimary
                          : AppColors.brandPrimary.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final int dashCount;

  const _DashedRingPainter({
    required this.color,
    required this.strokeWidth,
    this.dashCount = 12,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - strokeWidth;
    final dashAngle = math.pi / dashCount;

    for (int i = 0; i < dashCount * 2; i += 2) {
      final start = i * dashAngle;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        dashAngle * 0.6,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

class _ScanLinePainter extends CustomPainter {
  final double y;
  final double height;
  final Color color;

  const _ScanLinePainter({
    required this.y,
    required this.height,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.transparent,
        color.withValues(alpha: 0.15),
        color.withValues(alpha: 0.4),
        color.withValues(alpha: 0.15),
        Colors.transparent,
      ],
      stops: const [0, 0.3, 0.5, 0.7, 1],
    );

    final rect = Rect.fromLTWH(0, y - 30, size.width, 60);
    final paint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);

    // Bright line
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_ScanLinePainter old) => old.y != y;
}
