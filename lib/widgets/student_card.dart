import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../models/student.dart';
import '../theme/app_theme.dart';
import 'student_avatar.dart';

/// One student tile in the grid.
///
/// - Tap -> view
/// - Swipe right-to-left -> edit
/// - Long press (hold) -> delete
class StudentCard extends StatelessWidget {
  const StudentCard({
    super.key,
    required this.student,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final Student student;
  final VoidCallback onView;
  final Future<void> Function() onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);

    return Semantics(
      // Screen reader users can't swipe/hold easily, so expose the actions.
      customSemanticsActions: {
        const CustomSemanticsAction(label: 'Edit student'): onEdit,
        const CustomSemanticsAction(label: 'Delete student'): onDelete,
      },
      // The shadow stays put, and the clip keeps a swiped tile inside its
      // own grid cell instead of sliding over the tile next to it.
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.soft,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Dismissible(
            key: ValueKey('student-${student.id}'),
            direction: DismissDirection.endToStart,
            dismissThresholds: const {DismissDirection.endToStart: 0.3},
            // Opens the edit form, then returns false so the tile slides
            // back instead of being removed.
            confirmDismiss: (_) async {
              await onEdit();
              return false;
            },
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              color: AppColors.primary,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_rounded, color: Colors.white),
                  SizedBox(height: 4),
                  Text(
                    'Edit',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            child: Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: const BorderSide(color: AppColors.border),
              ),
              child: InkWell(
                borderRadius: radius,
                onTap: onView,
                onLongPress: () {
                  HapticFeedback.mediumImpact();
                  onDelete();
                },
                // Fill the whole grid cell (Dismissible lets it shrink).
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 18, 12, 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      StudentAvatar(student: student, size: 56),
                      const SizedBox(height: 12),
                      Text(
                        student.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Student ID #${student.displayId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Pill(label: '${student.age} yrs'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
