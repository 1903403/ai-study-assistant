import 'student_profile.dart';

/// Reads and updates the signed-in student's profile.
///
/// The profile row is *created* by a database trigger at sign-up, so this
/// interface only needs fetch and update.
abstract interface class ProfileRepository {
  /// The signed-in user's profile, or `null` if none exists yet.
  Future<StudentProfile?> fetchMyProfile();

  /// Saves changes to the signed-in user's profile.
  Future<void> updateMyProfile(StudentProfile profile);
}

/// User-facing profile error.
class ProfileException implements Exception {
  const ProfileException(this.message);
  final String message;

  @override
  String toString() => 'ProfileException: $message';
}
