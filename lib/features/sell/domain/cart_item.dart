import '../../../core/database/app_database.dart';

class CartItem {
  final String productId;
  final String productName;
  final double unitPrice;
  final int quantity;
  final int maxStock;

  const CartItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    this.maxStock = 999999,
  });

  double get lineTotal => unitPrice * quantity;

  CartItem copyWith({int? quantity, int? maxStock}) => CartItem(
    productId: productId,
    productName: productName,
    unitPrice: unitPrice,
    quantity: quantity ?? this.quantity,
    maxStock: maxStock ?? this.maxStock,
  );

  factory CartItem.fromProduct(Product p) => CartItem(
    productId: p.id,
    productName: p.name,
    unitPrice: p.price,
    quantity: 1,
    maxStock: p.stockQuantity,
  );
}
