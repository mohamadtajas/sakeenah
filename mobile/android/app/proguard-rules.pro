# Keep Flutter engine and plugin entry points.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Plugins that are instantiated by name from the manifest or that use
# reflection/serialization internally.
-keep class com.dexterous.** { *; }
-keep class com.ryanheise.** { *; }
-keep class es.antonborri.** { *; }

# Widget providers and the main activity are referenced from AndroidManifest.
-keep class app.sakeenah.** { *; }

# Drift / sqlite3 binds native libraries through FFI.
-keep class com.tekartik.** { *; }
-keep class org.sqlite.** { *; }

-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**
