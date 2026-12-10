import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  // Notification plugin instance.
  static final FlutterLocalNotificationsPlugin notifications =
      FlutterLocalNotificationsPlugin();

  // Initialize notification system and device timezone.
  static Future<void> initialize() async {
    tz.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await notifications.initialize(settings: initializationSettings);
  }

  // Request Android notification and exact alarm permissions.
  static Future<void> requestPermissions() async {
    final android = notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  // Cancel all notifications for one assignment.
  static Future<void> cancelAssignmentReminders(int assignmentId) async {
    for (int i = 1; i <= 3; i++) {
      await notifications.cancel(id: assignmentId * 10 + i);
    }
  }

  // Schedule assignment deadline notifications.
  static Future<void> scheduleAssignmentReminders({
    required int assignmentId,
    required String assignmentTitle,
    required DateTime deadline,
  }) async {
    // Cancel previous notifications first.
    await cancelAssignmentReminders(assignmentId);

    // Reminder times in hours.
    const reminderHours = [12, 6, 2];

    // Convert deadline into device local timezone.
    final localDeadline = tz.TZDateTime.from(deadline, tz.local);

    for (int i = 0; i < reminderHours.length; i++) {
      final hours = reminderHours[i];

      // Calculate notification time.
      final notificationTime = localDeadline.subtract(Duration(hours: hours));

      // Skip notifications whose time has already passed.
      if (!notificationTime.isAfter(tz.TZDateTime.now(tz.local))) {
        continue;
      }

      // Generate a unique ID for each notification.
      final notificationId = assignmentId * 10 + i + 1;

      // English notification messages.
      String message;

      if (hours == 12) {
        message =
            'Reminder: Your assignment "$assignmentTitle" is due in 12 hours. '
            'Please submit it on time.';
      } else if (hours == 6) {
        message =
            'Reminder: Your assignment "$assignmentTitle" is due in 6 hours. '
            'Don\'t forget to submit it!';
      } else {
        message =
            'Urgent: Your assignment "$assignmentTitle" is due in 2 hours. '
            'Please submit it as soon as possible.';
      }

      const notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          'assignment_deadline_channel',
          'Assignment Deadline Reminders',
          channelDescription: 'Notifications before assignment deadlines',
          importance: Importance.max,
          priority: Priority.high,
        ),
      );

      // Schedule notification.
      await notifications.zonedSchedule(
        id: notificationId,
        title: 'Assignment Deadline Reminder',
        body: message,
        scheduledDate: notificationTime,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }
}
