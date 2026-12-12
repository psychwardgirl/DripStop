import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// Offline Android local notification scheduler for renewals and free trials.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _renewalChannelId = 'renewal_reminders';
  static const String _renewalChannelName = 'Renewal Reminders';
  static const String _renewalChannelDesc =
      'Offline alerts before your subscriptions renew';

  static const String _trialChannelId = 'trial_alerts';
  static const String _trialChannelName = 'Free Trial Alerts';
  static const String _trialChannelDesc =
      'Urgent alerts before a free trial converts to a paid plan';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    _configureLocalTimezone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _renewalChannelId,
          _renewalChannelName,
          description: _renewalChannelDesc,
          importance: Importance.high,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _trialChannelId,
          _trialChannelName,
          description: _trialChannelDesc,
          importance: Importance.max,
        ),
      );
    }

    _initialized = true;
  }

  void _configureLocalTimezone() {
    final nowOffset = DateTime.now().timeZoneOffset;
    for (final entry in tz.timeZoneDatabase.locations.entries) {
      final tzNow = tz.TZDateTime.now(entry.value);
      if (tzNow.timeZoneOffset == nowOffset) {
        tz.setLocalLocation(entry.value);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  /// Requests Android 13+ notification and exact alarm permissions.
  Future<void> requestPermissions() async {
    try {
      await initialize();
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin == null) return;

      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Notification permission request skipped: $e');
    }
  }

  /// Schedules a 9:00 AM local notification `reminderDays` before renewal.
  /// Cancels any existing notification first when paused, canceled, or updated.
  Future<void> scheduleSubscriptionReminder(SubscriptionModel sub) async {
    final id = sub.id;
    if (id == null) return;

    try {
      await initialize();
      await _plugin.cancel(id);

      if (!sub.isActiveForBurn) {
        return;
      }

      final now = DateTime.now();
      final nextRenewal = BillingCalculator.nextRenewalDate(sub, now: now);
      var triggerLocal = DateTime(
        nextRenewal.year,
        nextRenewal.month,
        nextRenewal.day - sub.reminderDays,
        9,
        0,
      );

      // If the lead-time reminder window already passed, fall back to 9:00 AM
      // on the renewal day itself if that is still in the future.
      if (!triggerLocal.isAfter(now)) {
        final renewalMorning = DateTime(
          nextRenewal.year,
          nextRenewal.month,
          nextRenewal.day,
          9,
          0,
        );
        if (!renewalMorning.isAfter(now)) {
          return;
        }
        triggerLocal = renewalMorning;
      }

      final scheduledTz = tz.TZDateTime.from(triggerLocal, tz.local);
      final formattedAmount =
          BillingCalculator.formatCurrency(sub.amount, sub.currency);
      final isTrial = sub.isTrial;

      final title = isTrial
          ? 'Free trial ending soon: ${sub.name}'
          : 'Upcoming renewal: ${sub.name}';

      final daysLeft = BillingCalculator.daysUntilRenewal(sub, now: now);
      final timingText = daysLeft == 0
          ? 'today'
          : daysLeft == 1
              ? 'tomorrow'
              : 'in $daysLeft days';

      final body = isTrial
          ? 'Cancel before it charges $formattedAmount ($timingText).'
          : '$formattedAmount (${BillingCycle.label(sub.billingCycle)}) renews $timingText.';

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          isTrial ? _trialChannelId : _renewalChannelId,
          isTrial ? _trialChannelName : _renewalChannelName,
          channelDescription: isTrial ? _trialChannelDesc : _renewalChannelDesc,
          importance: isTrial ? Importance.max : Importance.high,
          priority: isTrial ? Priority.max : Priority.high,
        ),
      );

      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduledTz,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduledTz,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (e) {
      debugPrint('Failed to schedule notification for ${sub.name}: $e');
    }
  }

  Future<void> cancelReminder(int id) async {
    try {
      await initialize();
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('Failed to cancel notification $id: $e');
    }
  }

  Future<void> cancelAll() async {
    try {
      await initialize();
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Failed to cancel all notifications: $e');
    }
  }

  Future<void> rescheduleAll(List<SubscriptionModel> subscriptions) async {
    await cancelAll();
    for (final sub in subscriptions) {
      if (sub.isActiveForBurn && sub.id != null) {
        await scheduleSubscriptionReminder(sub);
      }
    }
  }
}
