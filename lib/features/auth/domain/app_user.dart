/// A signed-in user, as the rest of the app sees them.
///
/// This is a plain Dart class with no Supabase types in it. Keeping the
/// domain layer free of backend types means we can swap Supabase for a fake
/// (demo mode, tests) without touching any screen.
class AppUser {
  const AppUser({required this.id, required this.email, this.firstName});

  /// Unique id from the auth provider (Supabase user id in production).
  final String id;

  final String email;

  /// First name from the student's profile, used for friendly greetings.
  /// Null until the profile has been loaded / created.
  final String? firstName;

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.id == id &&
      other.email == email &&
      other.firstName == firstName;

  @override
  int get hashCode => Object.hash(id, email, firstName);
}
