import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../../core/config/env.dart';
import '../../profile/data/fake_profile_repository.dart';
import '../../profile/data/supabase_profile_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../../profile/domain/student_profile.dart';
import '../data/fake_auth_repository.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// The one place the app decides between fake and real backends.
///
/// Demo mode (or no Supabase config) → in-memory fakes.
/// Otherwise → Supabase (initialised in main.dart).
/// Tests override these providers with their own fakes.

/// Shared fake profile store, so FakeAuthRepository's sign-up and the
/// profile screens see the same data in demo mode.
final _fakeProfilesProvider = Provider((ref) => FakeProfileRepository());

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (Env.useFakeBackend) {
    final repo = FakeAuthRepository(profiles: ref.watch(_fakeProfilesProvider));
    ref.onDispose(repo.dispose);
    return repo;
  }
  return SupabaseAuthRepository(Supabase.instance.client);
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (Env.useFakeBackend) return ref.watch(_fakeProfilesProvider);
  return SupabaseProfileRepository(Supabase.instance.client);
});

/// The signed-in user as a stream, so widgets rebuild automatically when the
/// user signs in or out. `null` means signed out.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// The signed-in student's profile. Re-fetched whenever the user changes
/// (sign-in, sign-out, a different account).
final myProfileProvider = FutureProvider<StudentProfile?>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return null;
  return ref.watch(profileRepositoryProvider).fetchMyProfile();
});
