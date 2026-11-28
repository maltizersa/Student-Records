import 'package:flutter/material.dart';

import '../models/student.dart';
import '../theme/app_theme.dart';

/// Red circle with white initials.
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    super.key,
    required this.student,
    this.size = 46,
    this.onRed = false,
  });

  final Student student;
  final double size;

  /// White circle with red initials, for use on top of the red header.
  final bool onRed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onRed ? Colors.white : AppColors.primary,
        // Soft white halo around the white circle on the red header.
        boxShadow: onRed
            ? [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.22),
                  spreadRadius: 6,
                ),
              ]
            : null,
      ),
      child: Text(
        student.initials.isEmpty ? '?' : student.initials,
        style: TextStyle(
          color: onRed ? AppColors.primary : Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Small rounded label, like the "Present" badges in the design.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.color = AppColors.primary,
    this.background = AppColors.primarySoft,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
