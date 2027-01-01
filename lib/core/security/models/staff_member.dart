import '../pin_service.dart';

enum StaffRole {
  owner,
  cashier,
}

extension StaffRoleExt on StaffRole {
  String get label => switch (this) {
        StaffRole.owner => 'Store Owner',
        StaffRole.cashier => 'Cashier',
      };

  String get emoji => switch (this) {
        StaffRole.owner => '👑',
        StaffRole.cashier => '💼',
      };
}

class StaffMember {
  final String id;
  final String name;
  final StaffRole role;
  final String pinHash;
  final String pinSalt;
  final String? shopId;
  final bool isActive;
  final DateTime createdAt;

  const StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.pinHash,
    required this.pinSalt,
    this.shopId,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isOwner => role == StaffRole.owner;
  bool get isCashier => role == StaffRole.cashier;

  /// Check whether this operator is still using their default factory PIN (1234 for owner, 0000 for cashier)
  bool get isDefaultPin {
    final expected = isOwner ? '1234' : '0000';
    return pinHash == PinService.hashPin(expected, pinSalt);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role.name,
        'pinHash': pinHash,
        'pinSalt': pinSalt,
        'shopId': shopId,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
      };

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    return StaffMember(
      id: json['id'] as String,
      name: json['name'] as String,
      role: StaffRole.values.byName(json['role'] as String? ?? 'cashier'),
      pinHash: json['pinHash'] as String,
      pinSalt: json['pinSalt'] as String,
      shopId: json['shopId'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  StaffMember copyWith({
    String? id,
    String? name,
    StaffRole? role,
    String? pinHash,
    String? pinSalt,
    String? shopId,
    bool clearShopId = false,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return StaffMember(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      pinHash: pinHash ?? this.pinHash,
      pinSalt: pinSalt ?? this.pinSalt,
      shopId: clearShopId ? null : (shopId ?? this.shopId),
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
