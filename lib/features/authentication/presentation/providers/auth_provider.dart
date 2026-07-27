import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/datasources/firebase_auth_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';

// ── Infrastructure providers ──────────────────────────────────────────
final firebaseAuthProvider   = Provider((_) => FirebaseAuth.instance);
final firestoreProvider      = Provider((_) => FirebaseFirestore.instance);
final googleSignInProvider   = Provider((_) => GoogleSignIn(scopes: ['email', 'profile']));

final authDatasourceProvider = Provider((ref) => FirebaseAuthDatasource(
  auth:        ref.watch(firebaseAuthProvider),
  db:          ref.watch(firestoreProvider),
  googleSignIn: ref.watch(googleSignInProvider),
));

final authRepositoryProvider = Provider<AuthRepository>((ref) =>
  AuthRepositoryImpl(ref.watch(authDatasourceProvider)));

// ── Use case providers ────────────────────────────────────────────────
final loginUseCaseProvider         = Provider((ref) => LoginUseCase(ref.watch(authRepositoryProvider)));
final googleSignInUseCaseProvider  = Provider((ref) => GoogleSignInUseCase(ref.watch(authRepositoryProvider)));
final registerUseCaseProvider      = Provider((ref) => RegisterUseCase(ref.watch(authRepositoryProvider)));
final forgotPasswordUseCaseProvider = Provider((ref) => ForgotPasswordUseCase(ref.watch(authRepositoryProvider)));
final logoutUseCaseProvider        = Provider((ref) => LogoutUseCase(ref.watch(authRepositoryProvider)));

// ── Auth state stream (drives GoRouter redirect) ──────────────────────
final authStateProvider = StreamProvider<UserEntity?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

// ── Current user convenience ──────────────────────────────────────────
final currentUserProvider = Provider<UserEntity?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

// ── Auth actions notifier ─────────────────────────────────────────────
class AuthNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  AuthNotifier(this._ref) : super(const AsyncValue.data(null));

  Future<void> loginWithEmail({
    required String email,
    required String password,
    required void Function(String) onError,
    required void Function() onSuccess,
  }) async {
    state = const AsyncValue.loading();
    final result = await _ref.read(loginUseCaseProvider).call(
      email: email,
      password: password,
    );
    result.fold(
      (failure) {
        state = const AsyncValue.data(null);
        onError(failure.message);
      },
      (_) {
        state = const AsyncValue.data(null);
        onSuccess();
      },
    );
  }

  Future<void> loginWithGoogle({
    required void Function(String) onError,
    required void Function() onSuccess,
  }) async {
    state = const AsyncValue.loading();
    final result = await _ref.read(googleSignInUseCaseProvider).call();
    result.fold(
      (failure) {
        state = const AsyncValue.data(null);
        onError(failure.message);
      },
      (_) {
        state = const AsyncValue.data(null);
        onSuccess();
      },
    );
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required String role,
    String? company,
    String? phone,
    required void Function(String) onError,
    required void Function() onSuccess,
  }) async {
    state = const AsyncValue.loading();
    final result = await _ref.read(registerUseCaseProvider).call(
      email: email,
      password: password,
      displayName: displayName,
      role: role,
      company: company,
      phone: phone,
    );
    result.fold(
      (failure) {
        state = const AsyncValue.data(null);
        onError(failure.message);
      },
      (_) {
        state = const AsyncValue.data(null);
        onSuccess();
      },
    );
  }

  Future<void> sendPasswordReset({
    required String email,
    required void Function(String) onError,
    required void Function() onSuccess,
  }) async {
    state = const AsyncValue.loading();
    final result = await _ref.read(forgotPasswordUseCaseProvider).call(email);
    result.fold(
      (failure) {
        state = const AsyncValue.data(null);
        onError(failure.message);
      },
      (_) {
        state = const AsyncValue.data(null);
        onSuccess();
      },
    );
  }

  Future<void> logout() async {
    state = const AsyncValue.loading();
    await _ref.read(logoutUseCaseProvider).call();
    state = const AsyncValue.data(null);
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<void>>(AuthNotifier.new);
