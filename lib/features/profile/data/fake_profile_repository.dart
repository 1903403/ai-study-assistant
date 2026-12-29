import '../domain/profile_repository.dart';
import '../domain/student_profile.dart';

/// In-memory profile store for demo mode and tests.
///
/// Starts with a realistic sample student so the demo looks lived-in.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({StudentProfile? initial})
    : _profile = initial ?? sample;

  /// The demo student (invented data).
  static const sample = StudentProfile(
    firstName: 'Chiamaka',
    lastName: 'Okafor',
    level: EducationLevel.secondary,
    schoolClass: 'SS2',
    stream: SchoolStream.science,
    exams: ['WAEC', 'JAMB'],
    hardSubjects: ['Physics', 'Further Maths'],
    explanationStyle: ExplanationStyle.stepByStep,
    studyGoal: 'Score A1 in Physics and Maths in WAEC',
  );

  StudentProfile? _profile;

  /// Used by FakeAuthRepository at sign-up (mirrors the database trigger).
  void save(StudentProfile profile) => _profile = profile;

  @override
  Future<StudentProfile?> fetchMyProfile() async => _profile;

  @override
  Future<void> updateMyProfile(StudentProfile profile) async =>
      _profile = profile;
}
