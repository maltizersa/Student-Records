import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/student.dart';
import '../services/api_exception.dart';
import '../services/student_api.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/decor.dart';
import '../widgets/feedback.dart';
import '../widgets/loading_overlay.dart';

/// Add a student (POST) or, when [student] is given, edit one (PUT).
/// Pops with the saved [Student] from the server on success.
class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, required this.api, this.student});

  final StudentApi api;
  final Student? student;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _firstName = TextEditingController(
    text: widget.student?.firstName,
  );
  late final _lastName = TextEditingController(text: widget.student?.lastName);
  late final _age = TextEditingController(text: widget.student?.age.toString());

  bool _saving = false;
  String? _error;
  // Only start showing errors while typing after the first submit attempt.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  bool get _isEditing => widget.student != null;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    final firstName = _firstName.text.trim();
    final lastName = _lastName.text.trim();
    final age = int.parse(_age.text.trim());
    final existing = widget.student;

    if (existing != null &&
        firstName == existing.firstName &&
        lastName == existing.lastName &&
        age == existing.age) {
      showAppSnackBar(context, 'No changes to save.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await withMinDuration(
        existing == null
            ? widget.api.createStudent(
                firstName: firstName,
                lastName: lastName,
                age: age,
              )
            // Partial update: only send the fields that actually changed.
            : widget.api.updateStudent(
                existing.id,
                firstName: firstName != existing.firstName ? firstName : null,
                lastName: lastName != existing.lastName ? lastName : null,
                age: age != existing.age ? age : null,
              ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // How far the form card reaches up into the red header.
    const overlap = 32.0;

    // Keeps content readable on tablets by capping its width.
    Widget centered(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: child,
      ),
    );

    return LoadingOverlay(
      loading: _saving,
      message: _isEditing ? 'Saving changes...' : 'Adding student...',
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Student' : 'Add Student'),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Soft circles behind everything, so empty space isn't bare.
            const Positioned.fill(child: PageDecor()),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Red header, continuing down from the app bar.
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(28),
                        ),
                      ),
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: HeaderDecor(belowAppBar: true),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              8,
                              20,
                              26 + overlap,
                            ),
                            child: centered(
                              Appear(
                                child: _FormHeader(
                                  icon: _isEditing
                                      ? Icons.edit_note_rounded
                                      : Icons.person_add_alt_1_rounded,
                                  title: 'Student Information',
                                  subtitle: _isEditing
                                      ? 'Editing Student ID #${widget.student!.displayId}'
                                      : 'All fields are required.',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Pulled up so it sits across the header's bottom edge.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: centered(
                        Transform.translate(
                          offset: const Offset(0, -overlap),
                          child: Appear(
                            index: 1,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppShadows.floating,
                              ),
                              child: _buildForm(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      autovalidateMode: _autovalidate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _firstName,
            decoration: const InputDecoration(
              labelText: 'First name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) => validateName(value, 'First name'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _lastName,
            decoration: const InputDecoration(
              labelText: 'Last name',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) => validateName(value, 'Last name'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _age,
            decoration: const InputDecoration(
              labelText: 'Age',
              prefixIcon: Icon(Icons.cake_outlined),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            validator: validateAge,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _submit,
            child: Text(_isEditing ? 'Save Changes' : 'Add Student'),
          ),
        ],
      ),
    );
  }
}

/// Icon, title and subtitle, centered on the red header.
class _FormHeader extends StatelessWidget {
  const _FormHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.22),
                spreadRadius: 6,
              ),
            ],
          ),
          child: Icon(icon, color: AppColors.primary, size: 28),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}
