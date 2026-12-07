import 'package:flutter/material.dart';

/// Shared visual tokens for Toolmate — gradients, radii, feature accents.
class AppUi {
  AppUi._();

  static const double radiusLg = 24;
  static const double radiusMd = 16;
  static const double radiusSm = 12;

  static const Color brandBlue = Color(0xFF1E88E5);
  static const Color brandDeep = Color(0xFF1565C0);
  static const Color brandPurple = Color(0xFF7B1FA2);
  static const Color brandIndigo = Color(0xFF3949AB);
  static const Color brandTeal = Color(0xFF00838F);
  static const Color brandCyan = Color(0xFF00ACC1);
  static const Color brandEmerald = Color(0xFF00C853);
  static const Color brandOrange = Color(0xFFFF6D00);
  static const Color brandAmber = Color(0xFFFF8F00);
  static const Color brandPink = Color(0xFFE91E63);
  static const Color brandCoral = Color(0xFFF43F5E);

  static Color cardSurface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF161B24)
          : Colors.white;

  static Color cardBorder(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.1)
          : Colors.black.withValues(alpha: 0.06);

  static const LinearGradient brandHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandDeep, brandIndigo, brandTeal],
  );

  static LinearGradient pageBackground(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        scheme.primaryContainer.withValues(alpha: 0.55),
        scheme.surface,
        scheme.secondaryContainer.withValues(alpha: 0.35),
      ],
    );
  }

  static LinearGradient accentGradient(Color color) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, 0.25)!,
          color,
          Color.lerp(color, Colors.black, 0.12)!,
        ],
      );

  static List<BoxShadow> softGlow(Color color, {double opacity = 0.18}) => [
        BoxShadow(
          color: color.withValues(alpha: opacity),
          blurRadius: 12,
          offset: const Offset(0, 6),
        ),
      ];

  /// Soft page shell used across feature screens.
  static Widget gradientScaffold({
    required BuildContext context,
    required PreferredSizeWidget? appBar,
    required Widget body,
    Widget? floatingActionButton,
    bool extendBodyBehindAppBar = false,
  }) {
    return Scaffold(
      extendBodyBehindAppBar: appBar != null && extendBodyBehindAppBar,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: pageBackground(context)),
        child: body,
      ),
    );
  }
}

class FeatureAccent {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const FeatureAccent({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
