import 'package:flutter/material.dart';

import '../models/student.dart';
import '../services/api_exception.dart';
import '../services/student_api.dart';
import '../theme/app_theme.dart';
import '../widgets/decor.dart';
import '../widgets/delete_student_dialog.dart';
import '../widgets/feedback.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/student_avatar.dart';
import 'student_form_screen.dart';

/// Shows one student, loaded fresh from `GET /:id`.
///
/// Pops with `true` if the student was edited, deleted or turned out to be
/// missing, so the list knows to refresh.
class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({
    super.key,
    required this.api,
    required this.studentId,
  });

  final StudentApi api;
  final int studentId;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  Student? _student;
  bool _loading = true;
  bool _deleting = false;
  bool _notFound = false;
  String? _error;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final student = await withMinDuration(
        widget.api.fetchStudent(widget.studentId),
      );
      if (!mounted) return;
      setState(() => _student = student);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _notFound = e.isNotFound;
        _error = e.message;
        // The list is showing a student that no longer exists.
        if (e.isNotFound) _changed = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
      _notFound = false;
    });
    _load();
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<Student>(
      MaterialPageRoute(
        builder: (_) => StudentFormScreen(api: widget.api, student: _student),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _student = updated;
      _changed = true;
    });
    showAppSnackBar(context, '${updated.fullName} was updated.');
  }

  Future<void> _delete() async {
    final student = _student!;
    final confirmed = await confirmDeleteStudent(context, student: student);
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    var deleted = false;
    try {
      await withMinDuration(widget.api.deleteStudent(student.id));
      deleted = true;
    } catch (e) {
      // A 404 means someone already deleted it - the end result is the same.
      deleted = e is ApiException && e.isNotFound;
      if (!deleted && mounted) {
        showAppSnackBar(context, friendlyError(e), isError: true);
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }

    if (!deleted || !mounted) return;
    showAppSnackBar(context, '${student.fullName} was deleted.');
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _loading || _deleting;

    return LoadingOverlay(
      loading: busy,
      message: _deleting ? 'Deleting student...' : 'Loading student...',
      child: PopScope<Object?>(
        // Always hand `_changed` back to the list, even on the back button.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !busy) Navigator.of(context).pop(_changed);
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Student Details'),
            // Flat bottom when the red profile header continues below it.
            shape: _student == null || _loading
                ? const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  )
                : null,
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(child: PageDecor()),
              SafeArea(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    // The loading overlay covers the screen while loading.
    if (_loading) return const SizedBox.shrink();
    if (_notFound) {
      return StatusView(
        icon: Icons.person_off_outlined,
        iconColor: AppColors.danger,
        title: 'Student not found',
        message:
            'Student ID #${widget.studentId} no longer exists. '
            'It may have been deleted.',
        actionLabel: 'Back to list',
        actionIcon: Icons.arrow_back_rounded,
        onAction: () => Navigator.of(context).pop(true),
      );
    }
    if (_error != null) {
      return StatusView(
        icon: Icons.cloud_off_rounded,
        iconColor: AppColors.danger,
        title: "Couldn't load student",
        message: _error,
        actionLabel: 'Try again',
        onAction: _retry,
      );
    }

    final student = _student!;
    // How far the info tiles reach up into the red header.
    const overlap = 34.0;

    // Keeps content readable on tablets by capping its width.
    Widget centered(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: child,
        ),
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Red profile header, continuing down from the app bar.
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                const Positioned.fill(child: HeaderDecor(belowAppBar: true)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 30 + overlap),
                  child: _buildProfile(student),
                ),
              ],
            ),
          ),
          // Info as a 2 x 2 grid of tiles, pulled up across the header's
          // bottom edge. The tiles appear one after another.
          centered(
            Transform.translate(
              offset: const Offset(0, -overlap),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Appear(
                          index: 1,
                          child: _InfoTile(
                            icon: Icons.tag_rounded,
                            label: 'Student ID',
                            value: '${student.id}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Appear(
                          index: 2,
                          child: _InfoTile(
                            icon: Icons.person_outline_rounded,
                            label: 'First name',
                            value: student.firstName,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Appear(
                          index: 3,
                          child: _InfoTile(
                            icon: Icons.badge_outlined,
                            label: 'Last name',
                            value: student.lastName,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Appear(
                          index: 4,
                          child: _InfoTile(
                            icon: Icons.cake_outlined,
                            label: 'Age',
                            value: '${student.age}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // The pulled-up tiles already leave [overlap] of space above.
          centered(
            Appear(
              index: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Edit Student'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _delete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete Student'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Avatar, name, ID and age on the red header.
  Widget _buildProfile(Student student) {
    return Appear(
      child: Column(
        children: [
          StudentAvatar(student: student, size: 92, onRed: true),
          const SizedBox(height: 20),
          Text(
            student.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Student ID #${student.displayId}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 12),
          Pill(
            label: '${student.age} years old',
            color: AppColors.primary,
            background: Colors.white,
          ),
        ],
      ),
    );
  }
}

/// One fact about the student: icon, small label and the value.
class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.floating,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: AppColors.primary),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
