import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/services/app_package_info.dart';
import 'package:galaxythuo/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter tests', () {
    test('formatPrice formats round numbers cleanly', () {
      expect(formatPrice(100.0), 'KES 100');
      expect(formatPrice(250.0), 'KES 250');
    });

    test('formatPrice formats decimal numbers with 2 digits', () {
      expect(formatPrice(100.50), 'KES 100.50');
      expect(formatPrice(99.99), 'KES 99.99');
    });

    test('formatCurrency formats with locale decimals', () {
      expect(formatCurrency(150.0), contains('150.00'));
    });
  });

  group('AppPackageInfo tests', () {
    test('normalizedBuildNumber strips Android ABI offsets', () {
      const arm64Info = AppPackageInfo(version: '1.0.11', buildNumber: '2011');
      expect(arm64Info.normalizedBuildNumber, '11');

      const armV7Info = AppPackageInfo(version: '1.0.11', buildNumber: '1012');
      expect(armV7Info.normalizedBuildNumber, '12');

      const standardInfo = AppPackageInfo(version: '1.0.11', buildNumber: '12');
      expect(standardInfo.normalizedBuildNumber, '12');
    });
  });
}
