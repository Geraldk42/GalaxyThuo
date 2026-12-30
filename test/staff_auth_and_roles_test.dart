import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/security/auth_state_provider.dart';
import 'package:galaxythuo/core/security/pin_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Staff Auth & Role Security Tests', () {
    late ProviderContainer container;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(const FlutterSecureStorage()),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Default directory initializes Store Owner (1234) and Cashier 1 (0000)', () async {
      // Allow async initialization
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final staff = container.read(staffDirectoryProvider);
      expect(staff.length, 2);

      final owner = staff.firstWhere((s) => s.role == StaffRole.owner);
      final cashier = staff.firstWhere((s) => s.role == StaffRole.cashier);

      expect(owner.name, 'Store Owner');
      expect(owner.isOwner, isTrue);

      expect(cashier.name, 'Cashier 1');
      expect(cashier.isCashier, isTrue);

      // Verify salted hashes against known default PINs
      expect(PinService.hashPin('1234', owner.pinSalt), equals(owner.pinHash));
      expect(PinService.hashPin('0000', cashier.pinSalt), equals(cashier.pinHash));
    });

    test('Switching operator succeeds with valid PIN and fails with invalid PIN', () async {
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final staffList = container.read(staffDirectoryProvider);
      final cashier = staffList.firstWhere((s) => s.isCashier);
      final owner = staffList.firstWhere((s) => s.isOwner);

      // Initially, the current staff defaults to owner
      expect(container.read(currentStaffProvider).id, owner.id);
      expect(container.read(isOwnerProvider), isTrue);
      expect(container.read(canAccessReportsProvider), isTrue);
      expect(container.read(canAccessSettingsProvider), isTrue);

      // Attempt to switch to cashier with wrong PIN
      final wrongPinSuccess = await container.read(currentStaffProvider.notifier).switchStaff(
            staffId: cashier.id,
            pin: '9999',
          );
      expect(wrongPinSuccess, isFalse);
      expect(container.read(currentStaffProvider).id, owner.id); // unchanged

      // Switch to cashier with correct PIN (0000)
      final correctPinSuccess = await container.read(currentStaffProvider.notifier).switchStaff(
            staffId: cashier.id,
            pin: '0000',
          );
      expect(correctPinSuccess, isTrue);
      expect(container.read(currentStaffProvider).id, cashier.id);
      expect(container.read(isOwnerProvider), isFalse);
      expect(container.read(canAccessReportsProvider), isFalse);
      expect(container.read(canAccessSettingsProvider), isFalse);
    });

    test('Adding new staff member creates salted profile and allows authentication', () async {
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(staffDirectoryProvider.notifier);
      await notifier.addStaff(
        name: 'Sarah Mwangi',
        role: StaffRole.cashier,
        pin: '2468',
      );

      final updatedList = container.read(staffDirectoryProvider);
      expect(updatedList.length, 3);

      final sarah = updatedList.firstWhere((s) => s.name == 'Sarah Mwangi');
      expect(sarah.isCashier, isTrue);
      expect(PinService.hashPin('2468', sarah.pinSalt), equals(sarah.pinHash));

      // Authenticate as Sarah
      final success = await container.read(currentStaffProvider.notifier).switchStaff(
            staffId: sarah.id,
            pin: '2468',
          );
      expect(success, isTrue);
      expect(container.read(currentStaffProvider).name, 'Sarah Mwangi');
    });

    test('Updating staff PIN replaces salted hash and enforces 4-digit rule', () async {
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final staffList = container.read(staffDirectoryProvider);
      final cashier = staffList.firstWhere((s) => s.isCashier);

      // Rejects invalid length
      final shortFail = await container.read(staffDirectoryProvider.notifier).updateStaffPin(
            staffId: cashier.id,
            newPin: '123',
          );
      expect(shortFail, isFalse);

      // Updates successfully with 4 digits
      final updateSuccess = await container.read(staffDirectoryProvider.notifier).updateStaffPin(
            staffId: cashier.id,
            newPin: '5555',
          );
      expect(updateSuccess, isTrue);

      // Old PIN no longer works
      final oldAuth = await container.read(currentStaffProvider.notifier).switchStaff(
            staffId: cashier.id,
            pin: '0000',
          );
      expect(oldAuth, isFalse);

      // New PIN works
      final newAuth = await container.read(currentStaffProvider.notifier).switchStaff(
            staffId: cashier.id,
            pin: '5555',
          );
      expect(newAuth, isTrue);

      // Verify isDefaultPin is now false
      final refreshedCashier = container.read(staffDirectoryProvider).firstWhere((s) => s.id == cashier.id);
      expect(refreshedCashier.isDefaultPin, isFalse);
    });

    test('isDefaultPin detects default vs customized staff PINs', () async {
      final staffList = container.read(staffDirectoryProvider);
      final owner = staffList.firstWhere((s) => s.isOwner);
      expect(owner.isDefaultPin, isTrue);
    });
  });
}
