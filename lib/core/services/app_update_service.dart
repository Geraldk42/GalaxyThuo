import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_package_info.dart';

class AppUpdateInfo {
  final String versionName;
  final int versionCode;
  final String apkUrl;
  final String? releaseNotes;
  final bool isMandatory;

  const AppUpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    this.releaseNotes,
    this.isMandatory = false,
  });
}

class AppUpdateService {
  /// Check whether remote version is newer than local version
  static bool isNewerVersion({
    required int localCode,
    required int remoteCode,
    String? localName,
    String? remoteName,
  }) {
    // 1. Direct raw code comparison (works if both are raw e.g. 12 > 11, or both are ABI-offset e.g. 2012 > 2011)
    if (remoteCode > localCode) return true;

    // 2. Normalized comparison stripping ABI offsets (e.g. 2011 % 1000 = 11, vs 12)
    final normLocal = localCode >= 1000 ? localCode % 1000 : localCode;
    final normRemote = remoteCode >= 1000 ? remoteCode % 1000 : remoteCode;
    if (normRemote > normLocal) return true;

    // 3. Semantic version name comparison fallback (e.g. "1.0.11" > "1.0.10")
    if (localName != null &&
        remoteName != null &&
        localName.isNotEmpty &&
        remoteName.isNotEmpty &&
        localName != 'Unknown') {
      if (isSemVerNewer(remote: remoteName, local: localName)) {
        return true;
      }
    }

    return false;
  }

  /// Compare two semantic version strings (e.g. "1.0.11" vs "1.0.10")
  static bool isSemVerNewer({required String remote, required String local}) {
    try {
      final cleanRemote = remote.trim().replaceAll(RegExp(r'^v'), '');
      final cleanLocal = local.trim().replaceAll(RegExp(r'^v'), '');

      final rParts = cleanRemote.split('.').map((p) => int.tryParse(p) ?? 0).toList();
      final lParts = cleanLocal.split('.').map((p) => int.tryParse(p) ?? 0).toList();
      final maxLen = rParts.length > lParts.length ? rParts.length : lParts.length;

      for (int i = 0; i < maxLen; i++) {
        final r = i < rParts.length ? rParts[i] : 0;
        final l = i < lParts.length ? lParts[i] : 0;
        if (r > l) return true;
        if (r < l) return false;
      }
    } catch (_) {}
    return false;
  }

  /// Check Supabase for newer version
  static Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final packageInfo = await AppPackageInfo.fromPlatform();
      final localCode = int.tryParse(packageInfo.buildNumber) ?? 1;
      final localName = packageInfo.version;

      // Query the latest app version row from Supabase
      final response = await Supabase.instance.client
          .from('app_versions')
          .select()
          .eq('id', 'latest')
          .maybeSingle()
          .timeout(const Duration(seconds: 8));

      if (response == null) return null;

      final remoteCode = (response['version_code'] as num?)?.toInt() ?? 0;
      final remoteName = response['version_name'] as String? ?? '';
      var apkUrl = response['apk_url'] as String? ?? '';
      final notes = response['release_notes'] as String?;
      final mandatory = response['is_mandatory'] as bool? ?? false;

      // Route 32-bit armeabi-v7a split-ABI installs (versionCode 1000..1999) to the ARM32 APK
      if (localCode >= 1000 && localCode < 2000 && apkUrl.endsWith('galaxythuo-pos.apk')) {
        apkUrl = apkUrl.replaceFirst('galaxythuo-pos.apk', 'galaxythuo-pos-arm32.apk');
      }

      // Check if remote version is strictly newer via code or semver
      if (apkUrl.isNotEmpty &&
          isNewerVersion(
            localCode: localCode,
            remoteCode: remoteCode,
            localName: localName,
            remoteName: remoteName,
          )) {
        return AppUpdateInfo(
          versionName: remoteName,
          versionCode: remoteCode,
          apkUrl: apkUrl,
          releaseNotes: notes,
          isMandatory: mandatory,
        );
      }

      return null;
    } catch (e) {
      // Gracefully silent fail if table doesn't exist yet or device is offline
      debugPrint('AppUpdateService: Update check skipped ($e)');
      return null;
    }
  }
}
