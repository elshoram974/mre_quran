/// A permission or a setting of the phone that a feature leans on.
enum AppPermission {
  /// Showing notifications at all.
  notifications,

  /// Ringing on the minute (Android's «Alarms & reminders»).
  exactAlarms,

  /// Filling the screen with a ringing alarm (Android 14 and later); on iOS,
  /// being let set alarms at all (AlarmKit).
  fullScreen,

  /// The alarm volume of the phone, above zero.
  alarmVolume,

  /// Not being stopped to save the battery (Android).
  battery,

  /// The person's place.
  location,
}

/// A feature that does not work fully without something the phone must allow,
/// and what it needs, the most important first.
enum PermissionFeature {
  /// The alerts of the prayer times.
  prayerAlerts([
    AppPermission.notifications,
    AppPermission.exactAlarms,
    AppPermission.battery,
  ]),

  /// The adhan played at the prayer's time.
  adhan([
    AppPermission.notifications,
    AppPermission.exactAlarms,
    AppPermission.battery,
  ]),

  /// The reminder of the iqama.
  iqama([
    AppPermission.notifications,
    AppPermission.exactAlarms,
    AppPermission.battery,
  ]),

  /// The alarms before and after a prayer.
  prayerAlarms([
    AppPermission.notifications,
    AppPermission.exactAlarms,
    AppPermission.fullScreen,
    AppPermission.alarmVolume,
    AppPermission.battery,
  ]),

  /// The adhkar, weekly, fasting and the person's own reminders.
  reminders([AppPermission.notifications]),

  /// The hadith inside the notice at a prayer's time.
  hadith([AppPermission.notifications]);

  const PermissionFeature(this.needs);

  /// What it needs, in the order it is asked for.
  final List<AppPermission> needs;
}
