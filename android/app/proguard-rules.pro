# Flutter & Kotlin coroutines / JNI reflection rules
-keep class kotlin.Unit { *; }
-keep class kotlin.Result { *; }
-keep class kotlin.Result$Failure { *; }
-keep class kotlin.coroutines.Continuation { *; }
-keep class kotlin.coroutines.intrinsics.CoroutineSingletons { *; }
-keep class kotlin.coroutines.intrinsics.IntrinsicsKt { *; }

# Flutter shared_preferences plugin
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class dev.flutter.pigeon.shared_preferences_android.** { *; }

# Flutter youtube_player_android plugin (Pigeon JNI reflection & WebView JS bridge)
-keep class np.com.sarbagyastha.youtube_player_android.** { *; }
-keep class kotlin.jvm.internal.DefaultConstructorMarker { *; }
