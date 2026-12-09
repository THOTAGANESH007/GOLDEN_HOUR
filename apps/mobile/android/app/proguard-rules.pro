# The `wear` Flutter plugin references Wear OS system classes that only exist on
# watches (provided at runtime by the device, not bundled in the APK). On phones
# that code path is never used, so let R8 ignore the missing classes.
-dontwarn com.google.android.wearable.compat.WearableActivityController$AmbientCallback
-dontwarn com.google.android.wearable.compat.WearableActivityController
