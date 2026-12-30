import 'package:flutter/services.dart';

class AppPackageInfo {
  static const _channel = MethodChannel('com.galaxythuo.app/package_info');

  final String version;
  final String buildNumber;

  const AppPackageInfo({
    required this.version,
    required this.buildNumber,
  });

  /// Clean normalized build number, removing Android ABI split offset (e.g. 2011 -> 11, 1011 -> 11)
  String get normalizedBuildNumber {
    final parsed = int.tryParse(buildNumber);
    if (parsed != null && parsed >= 1000) {
      return (parsed % 1000).toString();
    }
    return buildNumber;
  }

  static AppPackageInfo? mockPlatformInfo;

  /// Retrieve version and build number directly from native platform
  static Future<AppPackageInfo> fromPlatform() async {
    if (mockPlatformInfo != null) {
      return mockPlatformInfo!;
    }
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>('getPackageInfo');
      if (data != null) {
        final ver = data['versionName'] as String?;
        final code = data['versionCode'] as String?;
        if (ver != null && ver.isNotEmpty) {
          return AppPackageInfo(
            version: ver,
            buildNumber: (code != null && code.isNotEmpty) ? code : '1',
          );
        }
      }
    } catch (_) {}
    return const AppPackageInfo(version: 'Unknown', buildNumber: '');
  }
}
