import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final now = DateTime.now().toIso8601String();
    await db.into(db.products).insert(
      ProductsCompanion(
        id: const Value('beer-1'),
        name: const Value('Tusker Lager'),
        category: const Value('beer'),
        price: const Value(250.0),
        stockQuantity: const Value(20),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await db.into(db.products).insert(
      ProductsCompanion(
        id: const Value('food-1'),
        name: const Value('Nyama Choma'),
        category: const Value('food'),
        price: const Value(800.0),
        stockQuantity: const Value(10),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Open tab -> addItemsToTab -> settleTab updates totals and stock atomically', () async {
    final now = DateTime.now().toIso8601String();
    await db.orderDao.insertFullOrder(
      order: OrdersCompanion(
        id: const Value('tab-1'),
        orderNumber: const Value('ORD-1001'),
        customerName: const Value('Table 4'),
        subtotal: const Value(500.0),
        taxAmount: const Value(0.0),
        total: const Value(500.0),
        paymentMethod: const Value('cash'),
        status: const Value('pending'),
        cashierId: const Value('cashier-1'),
        cashierName: const Value('John'),
        createdAt: Value(now),
      ),
      items: [
        const OrderItemsCompanion(
          id: Value('item-1'),
          orderId: Value('tab-1'),
          productId: Value('beer-1'),
          productName: Value('Tusker Lager'),
          unitPrice: Value(250.0),
          quantity: Value(2),
          lineTotal: Value(500.0),
        ),
      ],
    );

    var beer = await db.productDao.findById('beer-1');
    expect(beer?.stockQuantity, 18);

    // Append 1 more Tusker and 1 Nyama Choma
    await db.orderDao.addItemsToTab(
      orderId: 'tab-1',
      isTaxEnabled: false,
      taxRate: 16.0,
      newItems: const [
        OrderItemsCompanion(
          id: Value('item-2'),
          orderId: Value('tab-1'),
          productId: Value('beer-1'),
          productName: Value('Tusker Lager'),
          unitPrice: Value(250.0),
          quantity: Value(1),
          lineTotal: Value(250.0),
        ),
        OrderItemsCompanion(
          id: Value('item-3'),
          orderId: Value('tab-1'),
          productId: Value('food-1'),
          productName: Value('Nyama Choma'),
          unitPrice: Value(800.0),
          quantity: Value(1),
          lineTotal: Value(800.0),
        ),
      ],
    );

    beer = await db.productDao.findById('beer-1');
    final food = await db.productDao.findById('food-1');
    expect(beer?.stockQuantity, 17);
    expect(food?.stockQuantity, 9);

    final items = await db.orderDao.getItemsFor('tab-1');
    expect(items.length, 2);
    final beerLine = items.firstWhere((i) => i.productId == 'beer-1');
    expect(beerLine.quantity, 3);
    expect(beerLine.lineTotal, 750.0);

    // Settle tab with M-Pesa
    await db.orderDao.settleTab(orderId: 'tab-1', paymentMethod: 'mpesa');
    final settled = await (db.select(db.orders)..where((t) => t.id.equals('tab-1'))).getSingle();
    expect(settled.status, 'paid');
    expect(settled.paymentMethod, 'mpesa');
    expect(settled.total, 1550.0);
  });

  test('voidOrder marks order voided, restores stock, and rejects double void', () async {
    final now = DateTime.now().toIso8601String();
    await db.orderDao.insertFullOrder(
      order: OrdersCompanion(
        id: const Value('ord-1'),
        orderNumber: const Value('ORD-2001'),
        subtotal: const Value(500.0),
        taxAmount: const Value(0.0),
        total: const Value(500.0),
        paymentMethod: const Value('cash'),
        status: const Value('paid'),
        createdAt: Value(now),
      ),
      items: const [
        OrderItemsCompanion(
          id: Value('item-v1'),
          orderId: Value('ord-1'),
          productId: Value('beer-1'),
          productName: Value('Tusker Lager'),
          unitPrice: Value(250.0),
          quantity: Value(2),
          lineTotal: Value(500.0),
        ),
      ],
    );

    expect((await db.productDao.findById('beer-1'))?.stockQuantity, 18);

    await db.orderDao.voidOrder('ord-1');

    final voided = await (db.select(db.orders)..where((t) => t.id.equals('ord-1'))).getSingle();
    expect(voided.status, 'voided');
    expect((await db.productDao.findById('beer-1'))?.stockQuantity, 20);

    // Double void must throw and not restore stock twice
    await expectLater(db.orderDao.voidOrder('ord-1'), throwsStateError);
    expect((await db.productDao.findById('beer-1'))?.stockQuantity, 20);
  });
}
