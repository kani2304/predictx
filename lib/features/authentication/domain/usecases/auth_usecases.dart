import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

// ── Login ─────────────────────────────────────────────────────────────
class LoginUseCase {
  final AuthRepository _repo;
  const LoginUseCase(this._repo);

  Future<Either<Failure, UserEntity>> call({
    required String email,
    required String password,
  }) => _repo.signInWithEmail(email: email, password: password);
}

// ── Google Sign In ────────────────────────────────────────────────────
class GoogleSignInUseCase {
  final AuthRepository _repo;
  const GoogleSignInUseCase(this._repo);

  Future<Either<Failure, UserEntity>> call() => _repo.signInWithGoogle();
}

// ── Register ──────────────────────────────────────────────────────────
class RegisterUseCase {
  final AuthRepository _repo;
  const RegisterUseCase(this._repo);

  Future<Either<Failure, UserEntity>> call({
    required String email,
    required String password,
    required String displayName,
    required String role,
    String? company,
    String? phone,
  }) => _repo.registerWithEmail(
    email: email,
    password: password,
    displayName: displayName,
    role: role,
    company: company,
    phone: phone,
  );
}

// ── Forgot Password ───────────────────────────────────────────────────
class ForgotPasswordUseCase {
  final AuthRepository _repo;
  const ForgotPasswordUseCase(this._repo);

  Future<Either<Failure, void>> call(String email) =>
      _repo.sendPasswordResetEmail(email);
}

// ── Logout ────────────────────────────────────────────────────────────
class LogoutUseCase {
  final AuthRepository _repo;
  const LogoutUseCase(this._repo);

  Future<Either<Failure, void>> call() => _repo.signOut();
}

// ── Get Current User ──────────────────────────────────────────────────
class GetCurrentUserUseCase {
  final AuthRepository _repo;
  const GetCurrentUserUseCase(this._repo);

  Future<Either<Failure, UserEntity?>> call() => _repo.getCurrentUser();
}
