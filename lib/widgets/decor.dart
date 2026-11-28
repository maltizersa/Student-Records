import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Flat, see-through circles that decorate the red headers.
/// Purely visual: it never takes taps.
class HeaderDecor extends StatelessWidget {
  const HeaderDecor({super.key, this.belowAppBar = false});

  /// True when the header starts under an app bar. The big circle then sits
  /// lower, so the app bar doesn't cut it off with a straight edge.
  final bool belowAppBar;

  @override
  Widget build(BuildContext context) {
    final white = Colors.white;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: belowAppBar ? 24 : -80,
            right: belowAppBar ? -110 : -60,
            child: _Circle(size: 220, color: white.withValues(alpha: 0.07)),
          ),
          Positioned(
            top: 70,
            right: 120,
            child: _Circle(size: 14, color: white.withValues(alpha: 0.18)),
          ),
          Positioned(
            bottom: -70,
            right: 30,
            child: _Circle(size: 150, color: white.withValues(alpha: 0.05)),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: _Ring(
              size: 160,
              width: 20,
              color: white.withValues(alpha: 0.07),
            ),
          ),
        ],
      ),
    );
  }
}

/// Very light red circles in the page background, so empty space doesn't
/// look bare. Purely visual: it never takes taps.
class PageDecor extends StatelessWidget {
  const PageDecor({super.key});

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.primary.withValues(alpha: 0.05);
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: -110,
            bottom: -80,
            child: _Circle(size: 300, color: tint),
          ),
          Positioned(
            left: -60,
            bottom: 170,
            child: _Ring(size: 160, width: 24, color: tint),
          ),
        ],
      ),
    );
  }
}

/// Fades and slides [child] up into place when it first appears.
/// Higher [index] values start a little later, so lists appear one by one.
/// Shows [child] as-is when the user turned animations off.
class Appear extends StatelessWidget {
  const Appear({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final delay = 70.0 * index.clamp(0, 8);
    const length = 420.0;
    final total = delay + length;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total.round()),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Counts up to [value] (e.g. 0 -> 3) instead of just showing it.
class CountUpText extends StatelessWidget {
  const CountUpText({super.key, required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text('$value', style: style);
    }
    return TweenAnimationBuilder<double>(
      // Starts at 0 the first time. Later changes animate from the current
      // number (e.g. 3 -> 4 after adding a student).
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}', style: style),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.width, required this.color});

  final double size;
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: width),
      ),
    );
  }
}
