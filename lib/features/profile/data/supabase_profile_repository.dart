import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../domain/profile_repository.dart';
import '../domain/student_profile.dart';

/// Reads and writes the `profiles` table in Supabase.
///
/// Security note: the `.eq('id', userId)` filter is only there so the query
/// returns one row. What actually stops a user reading someone else's
/// profile is Row Level Security in the database, which applies no matter
/// what the app sends.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final sb.SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  @override
  Future<StudentProfile?> fetchMyProfile() async {
    final id = _userId;
    if (id == null) return null;
    try {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : StudentProfile.fromJson(row);
    } catch (_) {
      throw const ProfileException('Could not load your profile.');
    }
  }

  @override
  Future<void> updateMyProfile(StudentProfile profile) async {
    final id = _userId;
    if (id == null) throw const ProfileException('You are not signed in.');
    try {
      await _client.from('profiles').update(profile.toJson()).eq('id', id);
    } catch (_) {
      throw const ProfileException('Could not save your profile.');
    }
  }
}
