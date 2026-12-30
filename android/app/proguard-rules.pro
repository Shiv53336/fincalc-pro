# Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Google Play Core (required by Flutter deferred components engine)
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# The ads package brings WorkManager and its Room database, which are made by
# name when the app opens. Since Android's build tools 9 a class that is kept
# loses its constructor unless the rule names it, and the app then closes at once.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.ListenableWorker { <init>(android.content.Context, androidx.work.WorkerParameters); }
