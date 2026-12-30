import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/security/models/staff_member.dart';
import 'package:galaxythuo/core/security/pin_service.dart';
import 'package:galaxythuo/features/sell/data/providers/products_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProductCategory Tests', () {
    test('ProductCategory has correct labels and db values', () {
      expect(ProductCategory.food.label, 'Food');
      expect(ProductCategory.food.dbValue, 'food');

      expect(ProductCategory.beer.label, 'Beer');
      expect(ProductCategory.beer.dbValue, 'beer');

      expect(ProductCategory.spirits.label, 'Spirits');
      expect(ProductCategory.spirits.dbValue, 'spirits');

      expect(ProductCategory.wine.label, 'Wine');
      expect(ProductCategory.wine.dbValue, 'wine');

      expect(ProductCategory.cocktails.label, 'Cocktails');
      expect(ProductCategory.cocktails.dbValue, 'cocktails');

      expect(ProductCategory.softDrink.label, 'Soft Drinks');
      expect(ProductCategory.softDrink.dbValue, 'soft_drink');
    });
  });

  group('PinService & Cryptography Tests', () {
    test('PinService validates salted hashes and 4-digit requirement on change', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final pinService = PinService(const FlutterSecureStorage());

      // Default PIN should verify with 1234
      expect(await pinService.verifyPin('1234'), isTrue);
      expect(await pinService.verifyPin('0000'), isFalse);

      // Rejects PIN that is not 4 digits
      final tooShort = await pinService.changePin(oldPin: '1234', newPin: '12');
      expect(tooShort, isFalse);

      final tooLong = await pinService.changePin(oldPin: '1234', newPin: '12345');
      expect(tooLong, isFalse);

      final nonNumeric = await pinService.changePin(oldPin: '1234', newPin: 'abcd');
      expect(nonNumeric, isFalse);

      // Accepts valid 4-digit PIN with correct old PIN
      final changed = await pinService.changePin(oldPin: '1234', newPin: '9876');
      expect(changed, isTrue);
      expect(await pinService.verifyPin('9876'), isTrue);
      expect(await pinService.verifyPin('1234'), isFalse);
    });

    test('Salted SHA-256 generation produces distinct hashes for different salts', () {
      final salt1 = PinService.generateSalt();
      final salt2 = PinService.generateSalt();
      expect(salt1, isNot(equals(salt2)));

      final hash1 = PinService.hashPin('1234', salt1);
      final hash2 = PinService.hashPin('1234', salt2);
      expect(hash1, isNot(equals(hash2)));
      expect(hash1.length, 64); // SHA-256 produces 64 hex characters
    });

    test('isUsingDefaultPin identifies whether owner has changed PIN from 1234', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final pinService = PinService();

      // Initially default 1234 is configured
      expect(await pinService.isUsingDefaultPin(), isTrue);

      // Change PIN to 5678
      await pinService.changePin(oldPin: '1234', newPin: '5678');
      expect(await pinService.isUsingDefaultPin(), isFalse);

      // Reset back to 1234
      await pinService.resetToDefault();
      expect(await pinService.isUsingDefaultPin(), isTrue);
    });
  });

  group('StaffMember & Permissions Tests', () {
    test('StaffMember role permissions identify Owner vs Cashier correctly', () {
      final ownerSalt = PinService.generateSalt();
      final owner = StaffMember(
        id: 'owner-1',
        name: 'Alice Owner',
        role: StaffRole.owner,
        pinSalt: ownerSalt,
        pinHash: PinService.hashPin('1234', ownerSalt),
        createdAt: DateTime.now(),
      );

      final cashierSalt = PinService.generateSalt();
      final cashier = StaffMember(
        id: 'cashier-1',
        name: 'Bob Cashier',
        role: StaffRole.cashier,
        pinSalt: cashierSalt,
        pinHash: PinService.hashPin('0000', cashierSalt),
        createdAt: DateTime.now(),
      );

      expect(owner.isOwner, isTrue);
      expect(owner.isCashier, isFalse);
      expect(owner.role.label, 'Store Owner');

      expect(cashier.isOwner, isFalse);
      expect(cashier.isCashier, isTrue);
      expect(cashier.role.label, 'Cashier');
    });

    test('StaffMember serialization to/from JSON preserves attributes', () {
      final salt = PinService.generateSalt();
      final hash = PinService.hashPin('4321', salt);
      final staff = StaffMember(
        id: 'staff-99',
        name: 'Charlie',
        role: StaffRole.cashier,
        pinSalt: salt,
        pinHash: hash,
        isActive: true,
        createdAt: DateTime(2026, 9, 8),
      );

      final json = staff.toJson();
      final restored = StaffMember.fromJson(json);

      expect(restored.id, 'staff-99');
      expect(restored.name, 'Charlie');
      expect(restored.role, StaffRole.cashier);
      expect(restored.pinSalt, salt);
      expect(restored.pinHash, hash);
      expect(restored.isActive, isTrue);
    });
  });
}
