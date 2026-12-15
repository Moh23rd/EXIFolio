import 'dart:io';

import 'package:flutter/services.dart';

/// Schedules local reminders about unsaved editor work.
///
/// The phone schedules one alarm with the same id every time, so a second
/// request replaces the first instead of stacking a second reminder. The
/// Android side posts the notification when the alarm fires.
class UnsavedWorkReminder {
  const UnsavedWorkReminder();

  static const MethodChannel channel = MethodChannel('app.exifframe/reminders');

  /// How long after the app goes to the background the reminder arrives.
  static const Duration reminderDelay = Duration(hours: 1);

  /// True when Android lets the app show notifications.
  Future<bool> notificationsAllowed() async {
    if (!Platform.isAndroid) return false;
    try {
      return await channel.invokeMethod<bool>('notificationsAllowed') ?? false;
    } on Object {
      return false;
    }
  }

  /// Asks for the Android 13+ notification permission, or checks the switch
  /// on older phones. Returns true only when notifications can show.
  Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      return await channel.invokeMethod<bool>('requestPermission') ?? false;
    } on Object {
      return false;
    }
  }

  /// Sets the one reminder for [delay] from now. Returns true when Android
  /// accepted the alarm.
  Future<bool> schedule({Duration delay = reminderDelay}) async {
    if (!Platform.isAndroid) return false;
    try {
      return await channel.invokeMethod<bool>('schedule', {
            'delayMs': delay.inMilliseconds,
          }) ??
          false;
    } on Object {
      return false;
    }
  }

  /// Removes the pending reminder and any reminder already on screen.
  Future<void> cancel() async {
    if (!Platform.isAndroid) return;
    try {
      await channel.invokeMethod<void>('cancel');
    } on Object {
      // A cancelled reminder is best effort.
    }
  }

  /// Opens the phone page where notifications for EXIFolio can be allowed.
  Future<void> openSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await channel.invokeMethod<void>('openSettings');
    } on Object {
      // The user can still open the phone settings by hand.
    }
  }
}
