import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../profile/domain/student_profile.dart';
import '../../domain/validators.dart';
import '../widgets/auth_widgets.dart';
import 'sign_up_controller.dart';

/// Title and subtitle shown at the top of each step. Some copy uses answers
/// from earlier steps ("Nice to meet you, Ada").
({String title, String subtitle}) stepCopy(SignUpStep step, StudentProfile p) {
  switch (step) {
    case SignUpStep.name:
      return (
        title: 'Let\'s get to know you',
        subtitle: 'What should your tutor call you?',
      );
    case SignUpStep.level:
      return (
        title:
            'Nice to meet you${p.firstName.trim().isEmpty ? '' : ', ${p.firstName.trim()}'}!',
        subtitle: 'Where are you studying right now?',
      );
    case SignUpStep.details:
      return p.level == EducationLevel.secondary
          ? (
              title: 'Your class',
              subtitle: 'So explanations match your syllabus.',
            )
          : (
              title: 'Your course',
              subtitle: 'So explanations match what you\'re studying.',
            );
    case SignUpStep.preferences:
      return (
        title: 'How do you learn best?',
        subtitle: 'Your tutor will adapt to you. You can change this later.',
      );
    case SignUpStep.account:
      return (
        title: 'Last step',
        subtitle: 'Create your login to save your progress.',
      );
  }
}

/// Small helper: read the controller from any step.
SignUpController _ctrl(WidgetRef ref) =>
    ref.read(signUpControllerProvider.notifier);

// =============================================================================
// Step 1: name
// =============================================================================
class NameStep extends ConsumerWidget {
  const NameStep({super.key, required this.firstName, required this.lastName});

  final TextEditingController firstName;
  final TextEditingController lastName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        TextFormField(
          controller: firstName,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.givenName],
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => Validators.name(v, field: 'first name'),
          onChanged: (v) => _ctrl(ref).update((p) => p.copyWith(firstName: v)),
          decoration: const InputDecoration(
            labelText: 'First name',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: lastName,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.familyName],
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => Validators.name(v, field: 'last name'),
          onChanged: (v) => _ctrl(ref).update((p) => p.copyWith(lastName: v)),
          decoration: const InputDecoration(
            labelText: 'Last name',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Step 2: secondary school or university
// =============================================================================
class LevelStep extends ConsumerWidget {
  const LevelStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(signUpControllerProvider).profile.level;
    return Column(
      children: [
        SelectableCard(
          icon: Icons.backpack_outlined,
          title: EducationLevel.secondary.label,
          subtitle: 'JSS1 to SS3: WAEC, NECO and JAMB prep',
          selected: level == EducationLevel.secondary,
          onTap: () =>
              _ctrl(ref)
                  .update((p) => p.copyWith(level: EducationLevel.secondary)),
        ),
        const SizedBox(height: 14),
        SelectableCard(
          icon: Icons.school_outlined,
          title: EducationLevel.university.label,
          subtitle: 'Undergraduate courses, 100L to 600L',
          selected: level == EducationLevel.university,
          onTap: () =>
              _ctrl(ref)
                  .update((p) => p.copyWith(level: EducationLevel.university)),
        ),
      ],
    );
  }
}

// =============================================================================
// Step 3: class + stream + exams, or course + level + institution
// =============================================================================
class DetailsStep extends ConsumerWidget {
  const DetailsStep({
    super.key,
    required this.course,
    required this.institution,
  });

  final TextEditingController course;
  final TextEditingController institution;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(signUpControllerProvider).profile;
    return p.level == EducationLevel.secondary
        ? _secondary(context, ref, p)
        : _university(context, ref, p);
  }

  Widget _secondary(BuildContext context, WidgetRef ref, StudentProfile p) {
    final showStream = ProfileOptions.hasStream(p.schoolClass);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Class'),
        ChipPicker(
          options: ProfileOptions.secondaryClasses,
          selected: [?p.schoolClass],
          onChanged: (v) => _ctrl(ref).update(
            (p) => p.copyWith(
              schoolClass: v.firstOrNull,
              // Streams only exist from SS1 up.
              clearStream: !ProfileOptions.hasStream(v.firstOrNull),
            ),
          ),
        ),
        // The stream question appears only for SS classes.
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: showStream
              ? Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldLabel('Stream'),
                      for (final s in SchoolStream.values) ...[
                        SelectableCard(
                          title: s.label,
                          icon: switch (s) {
                            SchoolStream.science => Icons.science_outlined,
                            SchoolStream.arts => Icons.palette_outlined,
                            SchoolStream.commercial =>
                              Icons.trending_up_rounded,
                          },
                          selected: p.stream == s,
                          onTap: () =>
                              _ctrl(ref).update((p) => p.copyWith(stream: s)),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 24),
        const FieldLabel('Exams you\'re preparing for', optional: true),
        ChipPicker(
          multi: true,
          options: ProfileOptions.exams,
          selected: p.exams,
          onChanged: (v) => _ctrl(ref).update((p) => p.copyWith(exams: v)),
        ),
      ],
    );
  }

  Widget _university(BuildContext context, WidgetRef ref, StudentProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: course,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (v) => _ctrl(ref).update((p) => p.copyWith(course: v)),
          decoration: const InputDecoration(
            labelText: 'Course of study',
            hintText: 'e.g. Computer Science',
            prefixIcon: Icon(Icons.menu_book_outlined),
          ),
        ),
        const SizedBox(height: 24),
        const FieldLabel('Level'),
        ChipPicker(
          options: ProfileOptions.universityLevels,
          selected: [?p.universityLevel],
          onChanged: (v) =>
              _ctrl(ref)
                  .update((p) => p.copyWith(universityLevel: v.firstOrNull)),
        ),
        const SizedBox(height: 24),
        const FieldLabel('Institution', optional: true),
        TextFormField(
          controller: institution,
          textCapitalization: TextCapitalization.words,
          onChanged: (v) =>
              _ctrl(ref).update((p) => p.copyWith(institution: v)),
          decoration: const InputDecoration(
            hintText: 'e.g. University of Lagos',
            prefixIcon: Icon(Icons.account_balance_outlined),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Step 4: hard subjects, explanation style, goal
// =============================================================================
class PreferencesStep extends ConsumerWidget {
  const PreferencesStep({super.key, required this.goal});
  final TextEditingController goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(signUpControllerProvider).profile;
    final subjects = p.level == EducationLevel.secondary
        ? ProfileOptions.secondarySubjects
        : ProfileOptions.universitySubjects;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('How should your tutor explain things?'),
        for (final style in ExplanationStyle.values) ...[
          SelectableCard(
            title: style.label,
            subtitle: style.description,
            icon: switch (style) {
              ExplanationStyle.simple => Icons.bolt_rounded,
              ExplanationStyle.detailed => Icons.auto_stories_outlined,
              ExplanationStyle.stepByStep => Icons.format_list_numbered,
            },
            selected: p.explanationStyle == style,
            onTap: () =>
                _ctrl(ref).update((p) => p.copyWith(explanationStyle: style)),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 18),
        const FieldLabel('Subjects you find tough', optional: true),
        ChipPicker(
          multi: true,
          options: subjects,
          selected: p.hardSubjects,
          onChanged: (v) =>
              _ctrl(ref).update((p) => p.copyWith(hardSubjects: v)),
        ),
        const SizedBox(height: 24),
        const FieldLabel('Your main goal', optional: true),
        TextFormField(
          controller: goal,
          maxLength: 300,
          maxLines: 2,
          minLines: 1,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (v) => _ctrl(ref).update((p) => p.copyWith(studyGoal: v)),
          decoration: const InputDecoration(
            hintText: 'e.g. Get an A1 in Physics',
            prefixIcon: Icon(Icons.flag_outlined),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Step 5: email + password
// =============================================================================
class AccountStep extends StatefulWidget {
  const AccountStep({
    super.key,
    required this.formKey,
    required this.email,
    required this.password,
    required this.confirm,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController confirm;
  final VoidCallback onSubmit;

  @override
  State<AccountStep> createState() => _AccountStepState();
}

class _AccountStepState extends State<AccountStep> {
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Form(
      key: widget.formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: widget.email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              validator: Validators.email,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: widget.password,
              label: 'Password',
              autofillHints: const [AutofillHints.newPassword],
              validator: Validators.newPassword,
              onChanged: (_) => setState(() {}), // refresh strength meter
            ),
            const SizedBox(height: 8),
            PasswordStrengthMeter(password: widget.password.text),
            const SizedBox(height: 14),
            PasswordField(
              controller: widget.confirm,
              label: 'Confirm password',
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => widget.onSubmit(),
              validator: (v) =>
                  Validators.confirmPassword(v, widget.password.text),
            ),
            const SizedBox(height: 20),
            // Required by CLAUDE.md: tell users their content goes to Google's
            // free-tier AI, which may use it to improve its products.
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your questions and notes are processed by Google\'s '
                      'Gemini AI, and Google may use them to improve its '
                      'services. Please don\'t upload private or sensitive '
                      'documents.',
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
