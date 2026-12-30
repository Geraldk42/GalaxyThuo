// ─────────────────────────────────────────────────────────────────────────────
// supabase_config.dart
//
// HOW SECRETS WORK IN THIS PROJECT
// ─────────────────────────────────
// We use Flutter's --dart-define-from-file flag to inject secrets at runtime.
// This means:
//   ✅ Keys never appear in source code
//   ✅ Keys are never committed to git (.env.json is in .gitignore)
//   ✅ Different environments (dev/prod) just swap the .env.json file
//
// To run the app locally:
//   flutter run --dart-define-from-file=.env.json
//
// To build a release APK:
//   flutter build apk --dart-define-from-file=.env.json --release
//
// The .env.json file format (already created for you):
//   {
//     "SUPABASE_URL": "https://xxxx.supabase.co",
//     "SUPABASE_ANON_KEY": "sb_publishable_..."
//   }
// ─────────────────────────────────────────────────────────────────────────────

const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

/// Call this at startup to assert secrets are actually loaded.
/// If you forget the --dart-define-from-file flag, this will throw clearly
/// instead of giving a confusing network error.
void assertSecretsLoaded() {
  if (supabaseUrl.isEmpty) {
    throw StateError(
      '\n\n❌ SUPABASE_URL is empty!\n'
      'Run or build the app with: --dart-define-from-file=.env.json\n',
    );
  }
  if (supabaseAnonKey.isEmpty) {
    throw StateError(
      '\n\n❌ SUPABASE_ANON_KEY is empty!\n'
      'Run or build the app with: --dart-define-from-file=.env.json\n',
    );
  }
}
