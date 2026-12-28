import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake_auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Provides the [AuthRepository] for the whole app.
///
/// This is the single place where we decide *which* implementation to use.
/// Right now only the fake exists; in milestone 2 this becomes:
///
/// ```dart
/// Env.isDemo ? FakeAuthRepository() : SupabaseAuthRepository(Supabase.instance.client)
/// ```
///
/// Tests override this provider with their own fake.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repo = FakeAuthRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// The signed-in user as a stream, so widgets rebuild automatically when the
/// user signs in or out. `null` means signed out.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});
