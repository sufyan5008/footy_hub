# Fix for Meta/Facebook Audience Network Mediation
-dontwarn com.facebook.infer.annotation.**
-keepattributes *Annotation*

# Basic R8/ProGuard rules for AdMob
-keep public class com.google.android.gms.ads.** {
   public *;
}

# Keep standard Flutter/Android classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Flutter Deferred Components / Play Core fix
-dontwarn com.google.android.play.core.**
-dontwarn com.google.android.gms.common.**

# If you still see the Facebook errors from before, make sure these are there too:
-dontwarn com.facebook.infer.annotation.**
-keepattributes *Annotation*