import 'package:equatable/equatable.dart';

// ── Base Failure ──────────────────────────────────────────────────────
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object> get props => [message];
}

// ── Auth Failures ─────────────────────────────────────────────────────
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class InvalidCredentialsFailure extends Failure {
  const InvalidCredentialsFailure() : super('Invalid email or password');
}

class EmailAlreadyInUseFailure extends Failure {
  const EmailAlreadyInUseFailure() : super('Email is already registered');
}

class WeakPasswordFailure extends Failure {
  const WeakPasswordFailure() : super('Password must be at least 8 characters');
}

class UserNotFoundFailure extends Failure {
  const UserNotFoundFailure() : super('No account found with this email');
}

class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure() : super('Session expired. Please sign in again');
}

// ── Network Failures ──────────────────────────────────────────────────
class NetworkFailure extends Failure {
  const NetworkFailure() : super('No internet connection');
}

class ServerFailure extends Failure {
  const ServerFailure([String message = 'Server error. Please try again']) : super(message);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure() : super('Request timed out. Check your connection');
}

// ── Validation Failures ───────────────────────────────────────────────
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

// ── Unknown Failure ───────────────────────────────────────────────────
class UnknownFailure extends Failure {
  UnknownFailure({String? debugMessage})
      : super(debugMessage != null
            ? 'Something went wrong: $debugMessage'
            : 'Something went wrong. Please try again');
}


// ── Exceptions ────────────────────────────────────────────────────────
class AppException implements Exception {
  final String message;
  final int? statusCode;
  const AppException(this.message, {this.statusCode});

  @override
  String toString() => 'AppException($statusCode): $message';
}

class AuthException extends AppException {
  const AuthException(super.message, {super.statusCode});
}

class NetworkException extends AppException {
  const NetworkException(super.message, {super.statusCode});
}

class CacheException extends AppException {
  const CacheException(super.message);
}
