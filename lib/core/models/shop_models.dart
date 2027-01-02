enum TransferStatus {
  pending,
  approved,
  dispatched,
  received,
  rejected,
  completed;

  String get label => switch (this) {
        TransferStatus.pending => 'Pending',
        TransferStatus.approved => 'Approved',
        TransferStatus.dispatched => 'In Transit',
        TransferStatus.received => 'Received',
        TransferStatus.rejected => 'Rejected',
        TransferStatus.completed => 'Completed',
      };

  static TransferStatus fromString(String value) {
    return TransferStatus.values.firstWhere(
      (e) => e.name == value.toLowerCase(),
      orElse: () => TransferStatus.pending,
    );
  }
}

enum ShopType {
  warehouse,
  shop;

  String get label => switch (this) {
        ShopType.warehouse => 'Main Store (Warehouse)',
        ShopType.shop => 'Retail Shop',
      };

  static ShopType fromString(String? value) {
    return value?.toLowerCase() == 'warehouse' ? ShopType.warehouse : ShopType.shop;
  }
}

class StoreProfile {
  final String id;
  final String businessName;
  final String themeColorHex;
  final bool hasWarehouse;
  final bool onboardingCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StoreProfile({
    required this.id,
    required this.businessName,
    this.themeColorHex = '#D97706',
    this.hasWarehouse = true,
    this.onboardingCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  StoreProfile copyWith({
    String? id,
    String? businessName,
    String? themeColorHex,
    bool? hasWarehouse,
    bool? onboardingCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StoreProfile(
      id: id ?? this.id,
      businessName: businessName ?? this.businessName,
      themeColorHex: themeColorHex ?? this.themeColorHex,
      hasWarehouse: hasWarehouse ?? this.hasWarehouse,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class Shop {
  final String id;
  final String name;
  final String? location;
  final ShopType shopType;
  final bool isMain;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? syncedAt;

  const Shop({
    required this.id,
    required this.name,
    this.location,
    this.shopType = ShopType.shop,
    this.isMain = false,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.syncedAt,
  });

  bool get isWarehouse => shopType == ShopType.warehouse;

  Shop copyWith({
    String? id,
    String? name,
    String? location,
    ShopType? shopType,
    bool? isMain,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncedAt,
  }) {
    return Shop(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      shopType: shopType ?? this.shopType,
      isMain: isMain ?? this.isMain,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}

class ShopInventoryItem {
  final String id;
  final String shopId;
  final String productId;
  final int stockQuantity;
  final int lowStockThreshold;
  final DateTime updatedAt;
  final String? syncedAt;

  const ShopInventoryItem({
    required this.id,
    required this.shopId,
    required this.productId,
    required this.stockQuantity,
    this.lowStockThreshold = 5,
    required this.updatedAt,
    this.syncedAt,
  });
}

class StockTransfer {
  final String id;
  final String transferNumber;
  final String fromShopId;
  final String fromShopName;
  final String toShopId;
  final String toShopName;
  final String productId;
  final String productName;
  final int quantity;
  final TransferStatus status;
  final String requestedById;
  final String requestedByName;
  final String? approvedById;
  final String? approvedByName;
  final String? dispatchedById;
  final String? dispatchedByName;
  final DateTime? dispatchedAt;
  final String? receivedById;
  final String? receivedByName;
  final DateTime? receivedAt;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? syncedAt;

  const StockTransfer({
    required this.id,
    required this.transferNumber,
    required this.fromShopId,
    required this.fromShopName,
    required this.toShopId,
    required this.toShopName,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.status,
    required this.requestedById,
    required this.requestedByName,
    this.approvedById,
    this.approvedByName,
    this.dispatchedById,
    this.dispatchedByName,
    this.dispatchedAt,
    this.receivedById,
    this.receivedByName,
    this.receivedAt,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.syncedAt,
  });
}

class StockConsumption {
  final String id;
  final String shopId;
  final String shopName;
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double totalValue;
  final String reason;
  final String consumedById;
  final String consumedByName;
  final String authMethod; // 'biometric' | 'owner_pin'
  final String? notes;
  final DateTime createdAt;
  final String? syncedAt;

  const StockConsumption({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalValue,
    required this.reason,
    required this.consumedById,
    required this.consumedByName,
    required this.authMethod,
    this.notes,
    required this.createdAt,
    this.syncedAt,
  });
}

class CustomCategory {
  final String id;
  final String dbValue;
  final String label;
  final String emoji;
  final String colorHex;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? syncedAt;

  const CustomCategory({
    required this.id,
    required this.dbValue,
    required this.label,
    required this.emoji,
    this.colorHex = '#D97706',
    required this.createdAt,
    required this.updatedAt,
    this.syncedAt,
  });
}
