import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String email;
  final String displayName;
  final String role;
  final String? company;
  final String? phone;
  final String? photoUrl;
  final DateTime createdAt;
  final bool isEmailVerified;

  const UserEntity({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.company,
    this.phone,
    this.photoUrl,
    required this.createdAt,
    this.isEmailVerified = false,
  });

  bool get isAdmin      => role == 'admin';
  bool get isManager    => role == 'manager' || isAdmin;
  bool get isEngineer   => role == 'engineer' || isManager;
  bool get isTechnician => role == 'technician' || isEngineer;

  UserEntity copyWith({
    String? displayName,
    String? role,
    String? company,
    String? phone,
    String? photoUrl,
  }) => UserEntity(
    uid: uid,
    email: email,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    company: company ?? this.company,
    phone: phone ?? this.phone,
    photoUrl: photoUrl ?? this.photoUrl,
    createdAt: createdAt,
    isEmailVerified: isEmailVerified,
  );

  @override
  List<Object?> get props => [uid, email, displayName, role, company, phone];
}
