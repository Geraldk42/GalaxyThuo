# Flutter / Android ProGuard rules for Mautamu

# --------------------------------------------------------------------------
# Google ML Kit Barcode Scanning & Vision
# Prevents R8/ProGuard from stripping dynamic reflection and native code
# --------------------------------------------------------------------------
-keep class com.google.mlkit.** { *; }
-keep interface com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode_bundled.** { *; }
-keep class com.google.android.gms.vision.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# --------------------------------------------------------------------------
# Mobile Scanner Flutter Plugin
# --------------------------------------------------------------------------
-keep class dev.steenbakker.mobile_scanner.** { *; }
-dontwarn dev.steenbakker.mobile_scanner.**

# --------------------------------------------------------------------------
# AndroidX Camera / CameraX
# --------------------------------------------------------------------------
-keep class androidx.camera.** { *; }
-dontwarn androidx.camera.**

# --------------------------------------------------------------------------
# General Java / Kotlin Enum preservation for reflection
# --------------------------------------------------------------------------
-keepclassmembers class * extends java.lang.Enum {
    <fields>;
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
