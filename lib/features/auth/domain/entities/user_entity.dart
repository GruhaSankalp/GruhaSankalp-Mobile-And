import 'package:equatable/equatable.dart';

/// UI-facing role grouping. The backend is the source of truth via [roleId].
/// Buyer/Tenant both map to RoleIds.Buyer (0) server-side.
enum UserPersona { buyer, tenant, owner, builder, agent }

/// Backend role ID constants mirror Roles table:
///   0 = Buyer, 1 = Owner, 2 = Agent, 3 = Builder, 4 = Admin
abstract class RoleIds {
  static const int buyer = 0;
  static const int owner = 1;
  static const int agent = 2;
  static const int builder = 3;
  static const int admin = 4;
}

class UserEntity extends Equatable {
  final String id;
  final String phoneNumber;
  final String? fullName;
  final String? email;
  final UserPersona persona;
  final int roleId;
  final String? roleName;
  final String? city;
  final bool isVerified;
  final bool phoneVerified;
  final DateTime? memberSince;
  final String? accessToken;

  const UserEntity({
    required this.id,
    required this.phoneNumber,
    this.fullName,
    this.email,
    required this.persona,
    this.roleId = 0,
    this.roleName,
    this.city,
    this.isVerified = false,
    this.phoneVerified = false,
    this.memberSince,
    this.accessToken,
  });

  bool get isAdmin =>
      roleId == RoleIds.admin || (roleName?.toLowerCase() == 'admin');

  bool get isAgentOrAdmin =>
      isAdmin ||
      roleId == RoleIds.agent ||
      (roleName?.toLowerCase() == 'agent');

  /// Matches web `Header.tsx:723` (`['Owner', 'Builder', 'Admin']`).
  bool get isSellerHubRole =>
      isAdmin ||
      roleId == RoleIds.owner ||
      roleId == RoleIds.builder ||
      persona == UserPersona.owner ||
      persona == UserPersona.builder;

  bool get isLister =>
      isAdmin ||
      roleId == RoleIds.owner ||
      roleId == RoleIds.agent ||
      roleId == RoleIds.builder ||
      persona == UserPersona.owner ||
      persona == UserPersona.agent ||
      persona == UserPersona.builder;

  UserEntity copyWith({
    String? id,
    String? phoneNumber,
    String? fullName,
    String? email,
    UserPersona? persona,
    int? roleId,
    String? roleName,
    String? city,
    bool? isVerified,
    bool? phoneVerified,
    DateTime? memberSince,
    String? accessToken,
  }) {
    return UserEntity(
      id: id ?? this.id,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      persona: persona ?? this.persona,
      roleId: roleId ?? this.roleId,
      roleName: roleName ?? this.roleName,
      city: city ?? this.city,
      isVerified: isVerified ?? this.isVerified,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      memberSince: memberSince ?? this.memberSince,
      accessToken: accessToken ?? this.accessToken,
    );
  }

  @override
  List<Object?> get props => [
        id,
        phoneNumber,
        fullName,
        email,
        persona,
        roleId,
        roleName,
        city,
        isVerified,
        phoneVerified,
        memberSince,
        accessToken,
      ];
}

/// Maps a UserPersona to the backend RoleId used by /auth/signup, /auth/phone-login.
int personaToRoleId(UserPersona persona) {
  switch (persona) {
    case UserPersona.owner:
      return RoleIds.owner;
    case UserPersona.agent:
      return RoleIds.agent;
    case UserPersona.builder:
      return RoleIds.builder;
    case UserPersona.tenant:
    case UserPersona.buyer:
      return RoleIds.buyer;
  }
}

/// Maps a backend RoleId back to a UI-facing persona.
UserPersona roleIdToPersona(int roleId) {
  switch (roleId) {
    case RoleIds.owner:
      return UserPersona.owner;
    case RoleIds.agent:
      return UserPersona.agent;
    case RoleIds.builder:
      return UserPersona.builder;
    case RoleIds.admin:
    case RoleIds.buyer:
    default:
      return UserPersona.buyer;
  }
}
