import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings.dart';
import '../models/garment.dart';
import '../state/wardrobe_state.dart';

/// One reminder waiting to go off. [opens] is where a tap on it leads:
/// 'laundry', 'missing' or 'hamper'.
typedef Reminder = ({DateTime at, String title, String body, String opens});

/// The phone's side of reminders, so tests can stand in for it.
abstract interface class ReminderPhone {
  /// Shows the phone's permission alert the first time; afterwards, just
  /// says what was picked.
  Future<bool> ask();

  Future<bool> allowed();

  /// Drops every waiting reminder and sets these instead.
  Future<void> replace(List<Reminder> reminders);
}

/// Reminders the phone shows by itself, even with the app closed: nothing
/// is sent anywhere. They're worked out afresh whenever something changes,
/// so a load that's back or a piece that's found never nags.
abstract final class Reminders {
  /// Null where there are no reminders: on the web and on computers.
  static ReminderPhone? phone =
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android)
      ? _Plugin()
      : null;

  static bool get supported => phone != null;

  /// Where the last tapped reminder leads, until the app has gone there.
  static final opened = ValueNotifier<String?>(null);

  /// How many pieces make a full hamper.
  static const fullHamper = 10;

  static List<Reminder>? _set;
  static bool _queued = false;
  static Future<void> _last = Future.value();

  /// Brings the phone's reminders in line with [state]. Cheap to call on
  /// every change: it only talks to the phone when the plan is different.
  static void sync(WardrobeState state) {
    if (!supported || _queued) return;
    // Never turned on, nothing to do (and no reason to wake the plugin).
    if (_set == null && !state.anyReminders) return;
    _queued = true;
    scheduleMicrotask(() {
      _queued = false;
      final next = plan(state, S.forLanguage(state.language), DateTime.now());
      if (listEquals(next, _set)) return;
      _set = next;
      _last = _last.then((_) => phone?.replace(next)).catchError((Object e) => debugPrint('Reminders: $e'));
    });
  }

  @visibleForTesting
  static void reset(ReminderPhone? stand) {
    phone = stand;
    _set = null;
    _queued = false;
    opened.value = null;
  }

  /// Every reminder still to come, soonest first.
  static List<Reminder> plan(WardrobeState state, S s, DateTime now) {
    final all = <Reminder>[];
    if (state.pickUpReminders) {
      for (final b in state.activeBatches) {
        all.add((
          at: _daytime(b.createdAt.add(Duration(days: state.pickUpDays))),
          title: s.pickUpTitle,
          body: s.pickUpBody(s.loadName(b), b.laundromatName, state.pickUpDays),
          opens: 'laundry',
        ));
      }
    }
    if (state.missingReminders) {
      for (final b in state.completedBatches) {
        final gone = state.garments.where((g) => g.status == GarmentStatus.missing && g.currentBatchId == b.id).toList();
        final done = b.completedAt;
        if (gone.isEmpty || done == null) continue;
        all.add((
          at: _daytime(done.add(const Duration(days: 1))),
          title: s.missingReminderTitle(gone.length),
          body: s.missingReminderBody(gone.length == 1 ? gone.single.name : s.pieces(gone.length), s.loadName(b)),
          opens: 'missing',
        ));
      }
    }
    if (state.hamperReminders) {
      final dirty = state.withStatus(GarmentStatus.dirtyHamper);
      if (dirty.length >= fullHamper) {
        // The evening after the last piece went in.
        final last = dirty.map((g) => g.lastWornAt ?? g.dateAdded).reduce((a, b) => a.isAfter(b) ? a : b);
        var at = DateTime(last.year, last.month, last.day, 18);
        if (at.difference(last) < const Duration(hours: 1)) at = DateTime(last.year, last.month, last.day + 1, 18);
        all.add((at: at, title: s.hamperReminderTitle, body: s.hamperReminderBody(dirty.length), opens: 'hamper'));
      }
    }
    all
      ..removeWhere((r) => !r.at.isAfter(now))
      ..sort((a, b) => a.at.compareTo(b.at));
    // iPhone keeps at most 64.
    return all.take(60).toList();
  }

  /// The same day, but between 9 in the morning and 8 in the evening.
  static DateTime _daytime(DateTime t) {
    if (t.hour < 9) return DateTime(t.year, t.month, t.day, 9);
    if (t.hour >= 20) return DateTime(t.year, t.month, t.day, 20);
    return t;
  }
}

class _Plugin implements ReminderPhone {
  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _start();

  Future<void> _start() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_launcher_monochrome'),
        // Ask later, from the screen that says why.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => Reminders.opened.value = r.payload,
    );
    // The app was closed, and a tap on a reminder opened it.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) Reminders.opened.value = launch!.notificationResponse?.payload;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> ask() async {
    await _ready;
    return await _android?.requestNotificationsPermission() ??
        await _ios?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  @override
  Future<bool> allowed() async {
    await _ready;
    return await _android?.areNotificationsEnabled() ?? (await _ios?.checkPermissions())?.isEnabled ?? false;
  }

  @override
  Future<void> replace(List<Reminder> reminders) async {
    await _ready;
    await _plugin.cancelAllPendingNotifications();
    for (final (i, r) in reminders.indexed) {
      await _plugin.zonedSchedule(
        id: i,
        title: r.title,
        body: r.body,
        payload: r.opens,
        // The exact moment, so no time zone data is needed.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        // A few minutes either way is fine, and needs no extra permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('reminders', 'Reminders'),
          iOS: DarwinNotificationDetails(threadIdentifier: 'reminders'),
        ),
      );
    }
  }
}
