import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AuroraColors {
  static const cyan = Color(0xFF22D3EE);
  static const cyanDark = Color(0xFF0284C7);
  static const yellow = Color(0xFFFDE047);
  static const yellowDark = Color(0xFFCA8A04);
  static const emerald = Color(0xFF34D399);
  static const emeraldDark = Color(0xFF059669);
  static const violet = Color(0xFFA78BFA);
  static const violetDark = Color(0xFF7C3AED);
  static const rose = Color(0xFFFB7185);
  static const amber = Color(0xFFFBBF24);
  static const whatsapp = Color(0xFF16A34A);

  static const bgDark = Color(0xFF050816);
  static const bgLight = Color(0xFFEEF4FF);
}

class AuroraTheme {
  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AuroraColors.bgDark,
      colorScheme: const ColorScheme.dark(
        primary: AuroraColors.cyan,
        secondary: AuroraColors.violet,
        surface: Color(0xFF0C142B),
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: const Color(0xFFF3F7FF),
        displayColor: const Color(0xFFF3F7FF),
      ),
    );
  }

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AuroraColors.bgLight,
      colorScheme: const ColorScheme.light(
        primary: AuroraColors.cyanDark,
        secondary: AuroraColors.violetDark,
        surface: Color(0xFFF8FBFF),
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: const Color(0xFF0F172A),
        displayColor: const Color(0xFF0F172A),
      ),
    );
  }
}

/// Multi-layered animated-feel Aurora Gradient canvas behind frosted glass cards.
class AuroraBackground extends StatelessWidget {
  final Widget child;
  final bool isDark;

  const AuroraBackground({
    super.key,
    required this.child,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [
                      Color(0xFF040818),
                      Color(0xFF09122B),
                      Color(0xFF0D1333),
                      Color(0xFF071525),
                    ]
                  : const [
                      Color(0xFFEEF6FF),
                      Color(0xFFF5F0FF),
                      Color(0xFFECFDF5),
                    ],
            ),
          ),
        ),
        Positioned(
          top: -90,
          left: -70,
          child: _AuroraOrb(
            size: 300,
            color: (isDark ? AuroraColors.cyan : const Color(0xFF38BDF8))
                .withValues(alpha: isDark ? 0.28 : 0.34),
          ),
        ),
        Positioned(
          top: -60,
          right: -90,
          child: _AuroraOrb(
            size: 320,
            color: (isDark ? const Color(0xFF8B5CF6) : const Color(0xFFC084FC))
                .withValues(alpha: isDark ? 0.28 : 0.30),
          ),
        ),
        Positioned(
          bottom: -100,
          left: 40,
          child: _AuroraOrb(
            size: 280,
            color: (isDark ? AuroraColors.emerald : const Color(0xFF34D399))
                .withValues(alpha: isDark ? 0.20 : 0.25),
          ),
        ),
        child,
      ],
    );
  }
}

class _AuroraOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _AuroraOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Frosted Glassmorphism Card with top accent line and subtle specular border.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? topAccent;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.topAccent,
    this.borderColor,
    this.radius = 18,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final br = BorderRadius.circular(radius);

    final content = ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: br,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      Colors.white.withValues(alpha: 0.095),
                      Colors.white.withValues(alpha: 0.035),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.78),
                      Colors.white.withValues(alpha: 0.52),
                    ],
            ),
            border: Border.all(
              color: borderColor ??
                  (isDark
                      ? Colors.white.withValues(alpha: 0.16)
                      : Colors.white.withValues(alpha: 0.85)),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.38)
                    : const Color(0xFF1E3A8A).withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (topAccent != null)
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [topAccent!, topAccent!.withValues(alpha: 0.45)],
                    ),
                  ),
                ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: br, onTap: onTap, child: content),
    );
  }
}

/// Official Danantara Indonesia & PLN Emblem Capsule.
class BrandLogosCapsule extends StatelessWidget {
  final double height;
  const BrandLogosCapsule({super.key, this.height = 30});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: AuroraColors.cyan.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/logo-danantara.png', height: height),
          Container(
            width: 1,
            height: height * 0.72,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: Colors.black.withValues(alpha: 0.16),
          ),
          Image.asset('assets/images/logo-pln.png', height: height),
        ],
      ),
    );
  }
}
