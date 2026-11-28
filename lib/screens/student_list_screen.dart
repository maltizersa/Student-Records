import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/student.dart';
import '../services/api_exception.dart';
import '../services/student_api.dart';
import '../theme/app_theme.dart';
import '../widgets/decor.dart';
import '../widgets/delete_student_dialog.dart';
import '../widgets/feedback.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/student_avatar.dart';
import '../widgets/student_card.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';

/// Home screen: lists every student.
///
/// - Floating button -> add
/// - Tap a card -> view
/// - Swipe a card right-to-left -> edit
/// - Hold a card -> delete
/// - Pull down or tap the refresh button -> reload
class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key, this.api});

  /// Injected in tests. When null the screen creates (and closes) its own.
  final StudentApi? api;

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  late final StudentApi _api = widget.api ?? StudentApi();
  final _search = TextEditingController();

  List<Student> _students = const [];
  String _query = '';
  String? _error;

  /// True until the first load finishes.
  bool _loading = true;

  /// Text for the loading overlay while refreshing/deleting. Null = hidden.
  String? _busyMessage;

  /// The students that match the search box (all of them when it's empty).
  List<Student> get _visibleStudents =>
      _students.where((s) => s.matches(_query)).toList();

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  @override
  void dispose() {
    _search.dispose();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  Future<void> _loadStudents() async {
    try {
      final students = await withMinDuration(_api.fetchStudents());
      if (!mounted) return;
      setState(() {
        _students = students;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      final message = friendlyError(e);
      if (_students.isEmpty) {
        setState(() => _error = message);
      } else {
        // Keep showing the old list and just report the failure.
        showAppSnackBar(context, message, isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _busyMessage = null;
        });
      }
    }
  }

  Future<void> _refresh() async {
    if (_loading || _busyMessage != null) return;
    setState(() => _busyMessage = 'Refreshing...');
    await _loadStudents();
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _loadStudents();
  }

  Future<void> _addStudent() async {
    final created = await Navigator.of(context).push<Student>(
      MaterialPageRoute(builder: (_) => StudentFormScreen(api: _api)),
    );
    if (created == null || !mounted) return;
    setState(() {
      _students = [..._students, created];
      _error = null;
    });
    showAppSnackBar(context, '${created.fullName} was added.');
  }

  Future<void> _viewStudent(Student student) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StudentDetailScreen(api: _api, studentId: student.id),
      ),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _editStudent(Student student) async {
    final updated = await Navigator.of(context).push<Student>(
      MaterialPageRoute(
        builder: (_) => StudentFormScreen(api: _api, student: student),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _students = [for (final s in _students) s.id == updated.id ? updated : s];
    });
    showAppSnackBar(context, '${updated.fullName} was updated.');
  }

  Future<void> _deleteStudent(Student student) async {
    final confirmed = await confirmDeleteStudent(context, student: student);
    if (!confirmed || !mounted) return;

    setState(() => _busyMessage = 'Deleting student...');
    var deleted = false;
    try {
      await withMinDuration(_api.deleteStudent(student.id));
      deleted = true;
    } catch (e) {
      // A 404 means someone already deleted it - the end result is the same.
      deleted = e is ApiException && e.isNotFound;
      if (!deleted && mounted) {
        showAppSnackBar(context, friendlyError(e), isError: true);
      }
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }

    if (!deleted || !mounted) return;
    setState(() {
      _students = _students.where((s) => s.id != student.id).toList();
    });
    showAppSnackBar(context, '${student.fullName} was deleted.');
  }

  @override
  Widget build(BuildContext context) {
    // The count is unknown while loading or if the first load failed.
    final countUnknown = _loading || (_error != null && _students.isEmpty);
    final visible = _visibleStudents;
    final searching = _query.trim().isNotEmpty;

    return LoadingOverlay(
      loading: _loading || _busyMessage != null,
      message: _busyMessage ?? 'Loading students...',
      // Dark status bar icons once the red header scrolls away.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Soft circles behind everything, so empty space isn't bare.
              const Positioned.fill(child: PageDecor()),
              _buildList(countUnknown, visible, searching),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addStudent,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Add Student'),
          ),
        ),
      ),
    );
  }

  Widget _buildList(bool countUnknown, List<Student> visible, bool searching) {
    return SafeArea(
      // The red header runs up behind the status bar.
      top: false,
      bottom: false,
      child: RefreshIndicator(
        edgeOffset: MediaQuery.paddingOf(context).top,
        // Return right away so the overlay shows progress instead of
        // the pull-down spinner.
        onRefresh: () async => unawaited(_refresh()),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Keep content readable on wide screens by capping its
            // width.
            const maxContentWidth = 1000.0;
            final width = constraints.maxWidth;
            final side = width > maxContentWidth + 32
                ? (width - maxContentWidth) / 2
                : 16.0;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _Header(
                    side: side,
                    onRefresh: _refresh,
                    total: countUnknown ? null : _students.length,
                    search: _SearchField(
                      controller: _search,
                      enabled: _students.isNotEmpty,
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 24, side, 12),
                  sliver: SliverToBoxAdapter(
                    child: _SectionTitle(
                      title: searching ? 'Search Results' : 'All Students',
                      count: countUnknown ? null : visible.length,
                      showHints: !_loading && _students.isNotEmpty,
                    ),
                  ),
                ),
                _buildContent(visible, side),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent(List<Student> visible, double side) {
    // The loading overlay covers the screen during the first load.
    if (_loading) return const SliverToBoxAdapter();
    if (_error != null && _students.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: StatusView(
          icon: Icons.wifi_off_rounded,
          iconColor: AppColors.danger,
          title: "Couldn't load students",
          message: _error,
          actionLabel: 'Try again',
          onAction: _retry,
        ),
      );
    }
    if (_students.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: StatusView(
          icon: Icons.school_outlined,
          title: 'No students yet',
          message: 'Tap "Add Student" to create the first record.',
        ),
      );
    }
    if (visible.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: StatusView(
          icon: Icons.search_off_rounded,
          title: 'No matches',
          message: 'No student matches "${_query.trim()}".',
          actionLabel: 'Clear search',
          actionIcon: Icons.close_rounded,
          onAction: _clearSearch,
        ),
      );
    }

    // Tiles: two per row on phones (even at 320px), more on wider screens.
    // Taller when the user picked bigger text, so nothing gets cut off.
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return SliverPadding(
      // Extra bottom space so the floating button never covers a tile.
      padding: EdgeInsets.fromLTRB(side, 0, side, 100),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisExtent: 180 * textScale,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: visible.length,
        itemBuilder: (_, i) {
          final student = visible[i];
          // Tiles slide in one after another.
          return Appear(
            key: ValueKey('appear-${student.id}'),
            index: i,
            child: StudentCard(
              student: student,
              onView: () => _viewStudent(student),
              onEdit: () => _editStudent(student),
              onDelete: () => _deleteStudent(student),
            ),
          );
        },
      ),
    );
  }
}

/// Red header: greeting, title, refresh and the student total, with the
/// search bar sitting across its bottom edge.
class _Header extends StatelessWidget {
  const _Header({
    required this.side,
    required this.onRefresh,
    required this.total,
    required this.search,
  });

  /// Horizontal padding, so everything lines up with the tiles below.
  final double side;
  final VoidCallback onRefresh;

  /// Null shows "--" (still loading, or the first load failed).
  final int? total;
  final Widget search;

  /// How much of the search bar hangs below the red header.
  static const _below = 26.0;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    final top = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: _below,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            // White status bar icons on top of the red.
            value: SystemUiOverlayStyle.light,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              child: ColoredBox(color: AppColors.primary, child: HeaderDecor()),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(side, top + 20, side, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$greeting,',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Student Records',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white.withValues(alpha: 0.14),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Refresh',
                      onPressed: onRefresh,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SummaryCard(total: total),
              const SizedBox(height: 22),
              search,
            ],
          ),
        ),
      ],
    );
  }
}

/// The student total, as a see-through strip on the red header.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total});

  /// Null shows "--" (still loading, or the first load failed).
  final int? total;

  static const _totalStyle = TextStyle(
    fontSize: 26,
    height: 1.1,
    fontWeight: FontWeight.w800,
    color: Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Total Students',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
          if (total == null)
            const Text('--', style: _totalStyle)
          else
            CountUpText(value: total!, style: _totalStyle),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.enabled,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    );

    // White search bar with a soft shadow, floating on the header's edge.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.floating,
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        // Hide the keyboard when tapping anywhere else (e.g. a result).
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          hintText: 'Search by name or ID',
          prefixIcon: const Icon(Icons.search_rounded),
          prefixIconColor: AppColors.primary,
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: border,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.count,
    required this.showHints,
  });

  final String title;

  /// Null hides the count badge.
  final int? count;
  final bool showHints;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: AppColors.textDark,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 8),
              Pill(
                label: '$count',
                color: Colors.white,
                background: AppColors.primary,
              ),
            ],
          ],
        ),
        // if (showHints) ...[
        //   const SizedBox(height: 8),
        //   const Wrap(
        //     spacing: 14,
        //     runSpacing: 6,
        //     children: [
        //       _Hint(icon: Icons.touch_app_outlined, label: 'Tap to view'),
        //       _Hint(
        //         icon: Icons.swipe_left_outlined,
        //         label: 'Swipe left to edit',
        //       ),
        //       _Hint(icon: Icons.pan_tool_outlined, label: 'Hold to delete'),
        //     ],
        //   ),
        // ],
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
