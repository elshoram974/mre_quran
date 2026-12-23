# Huawei's Push Kit reaches its own classes by name (Huawei's obfuscation
# rules; D-222). The Flutter Gradle plugin adds this file to release builds.
-keepattributes *Annotation*,Exceptions,InnerClasses,Signature,SourceFile,LineNumberTable
-keep class com.huawei.hianalytics.** { *; }
-keep class com.huawei.updatesdk.** { *; }
-keep class com.huawei.hms.** { *; }
# Parts of EMUI itself, and libraries the SDK uses only when they are there.
-dontwarn com.huawei.android.os.**
-dontwarn com.huawei.hianalytics.**
-dontwarn com.huawei.libcore.io.**
-dontwarn org.bouncycastle.crypto.**
