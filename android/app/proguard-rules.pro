# Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**

# XGBoost / ML (if bundled natively)
-keep class ml.dmlc.** { *; }

# ARCore
-keep class com.google.ar.core.** { *; }
-dontwarn com.google.ar.**

# Kotlin
-keep class kotlin.** { *; }
-dontwarn kotlin.**

# MQTT
-keep class org.eclipse.paho.** { *; }
-dontwarn org.eclipse.paho.**

# JSON / Gson
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
