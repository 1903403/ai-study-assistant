import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../profile/domain/student_profile.dart';
import '../../domain/auth_repository.dart';
import '../../domain/validators.dart';
import '../auth_providers.dart';

/// The steps of the sign-up flow, in order.
enum SignUpStep { name, level, details, preferences, account }

/// Everything the sign-up flow knows so far.
class SignUpState {
  const SignUpState({
    this.step = SignUpStep.name,
    this.profile = const StudentProfile(),
    this.submitting = false,
    this.error,
  });

  final SignUpStep step;
  final StudentProfile profile;
  final bool submitting;
  final String? error;

  int get stepNumber => step.index + 1;
  static int get totalSteps => SignUpStep.values.length;

  SignUpState copyWith({
    SignUpStep? step,
    StudentProfile? profile,
    bool? submitting,
    String? error,
    bool clearError = false,
  }) => SignUpState(
    step: step ?? this.step,
    profile: profile ?? this.profile,
    submitting: submitting ?? this.submitting,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Whether [profile] has everything [step] requires, so "Continue" can be
/// enabled. A pure function, unit-tested in sign_up_controller_test.dart.
///
/// The account step (email/password) is checked by its form instead, so it
/// always returns true here.
bool isStepComplete(SignUpStep step, StudentProfile profile) {
  switch (step) {
    case SignUpStep.name:
      return Validators.name(profile.firstName) == null &&
          Validators.name(profile.lastName) == null;
    case SignUpStep.level:
      return profile.level != null;
    case SignUpStep.details:
      if (profile.level == EducationLevel.secondary) {
        final needsStream = ProfileOptions.hasStream(profile.schoolClass);
        return profile.schoolClass != null &&
            (!needsStream || profile.stream != null);
      }
      return (profile.course?.trim().isNotEmpty ?? false) &&
          profile.universityLevel != null;
    case SignUpStep.preferences:
      return profile.explanationStyle != null;
    case SignUpStep.account:
      return true;
  }
}

/// Drives the sign-up flow: holds the answers while the student moves between
/// steps (going back never loses anything), then creates the account.
class SignUpController extends Notifier<SignUpState> {
  @override
  SignUpState build() => const SignUpState();

  /// Applies a change to the draft profile, e.g.
  /// `update((p) => p.copyWith(firstName: 'Ada'))`.
  void update(StudentProfile Function(StudentProfile p) change) {
    state = state.copyWith(profile: change(state.profile), clearError: true);
  }

  bool get canContinue => isStepComplete(state.step, state.profile);

  void next() {
    if (!canContinue || state.step == SignUpStep.account) return;
    state = state.copyWith(step: SignUpStep.values[state.step.index + 1]);
  }

  /// Goes back one step. Returns false on the first step, so the screen can
  /// close the whole flow instead.
  bool back() {
    if (state.step == SignUpStep.name) return false;
    state = state.copyWith(
      step: SignUpStep.values[state.step.index - 1],
      clearError: true,
    );
    return true;
  }

  /// Creates the account. Returns `true` if the user is now signed in (the
  /// router then takes them Home), `false` if they must confirm their email,
  /// or `null` on error (shown via `state.error`).
  Future<bool?> submit({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(submitting: true, clearError: true);
    try {
      final signedIn = await ref
          .read(authRepositoryProvider)
          .signUp(email: email, password: password, profile: state.profile);
      state = state.copyWith(submitting: false);
      return signedIn;
    } on AuthException catch (e) {
      state = state.copyWith(submitting: false, error: e.message);
      return null;
    }
  }
}

/// autoDispose: leaving the flow throws the draft away, so starting sign-up
/// again begins fresh.
final signUpControllerProvider =
    NotifierProvider.autoDispose<SignUpController, SignUpState>(
      SignUpController.new,
    );
