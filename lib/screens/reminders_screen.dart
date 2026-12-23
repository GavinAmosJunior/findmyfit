import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../models/laundry_batch.dart';
import '../services/reminders.dart';
import '../state/app_scope.dart';
import '../state/wardrobe_state.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/explainer.dart';
import '../widgets/grouped_section.dart';

/// Which reminders to get, and how long a load may be out first.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  static const _days = [1, 2, 3, 5, 7];

  /// Whether the phone lets us through; null until it has said.
  bool? _allowed;
  late final _lifecycle = AppLifecycleListener(onResume: _check);

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final allowed = await Reminders.phone?.allowed();
    if (mounted) setState(() => _allowed = allowed);
  }

  static void _openSettings() => AppSettings.openAppSettings(type: AppSettingsType.notification);

  /// Turning one on asks the phone first; without a yes it stays off.
  Future<void> _turn(bool on, void Function() apply) async {
    HapticFeedback.selectionClick();
    if (on) {
      final ok = await Reminders.phone?.ask() ?? false;
      if (!mounted) return;
      setState(() => _allowed = ok);
      if (!ok) {
        final s = S.of(context);
        showMessage(context, s.notificationsOff, actionLabel: s.settings, onAction: _openSettings);
        return;
      }
    }
    apply();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = AppScope.of(context);
    final quiet = context.text.bodyMedium?.copyWith(color: context.palette.secondaryText);

    return Scaffold(
      appBar: AppBar(title: Text(s.reminders)),
      body: ListView(
        padding: EdgeInsets.only(top: 8, bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          // Turned off for the whole app in the phone's Settings.
          if (_allowed == false && state.anyReminders)
            GroupedSection(
              children: [
                ListTile(
                  leading: Icon(AppIcons.warning, color: context.palette.signal),
                  title: Text(s.notificationsOff),
                  subtitle: Text(s.openSettings),
                  onTap: _openSettings,
                ),
              ],
            ),
          GroupedSection(
            footer: s.pickUpRemindersFooter,
            children: [
              SwitchListTile.adaptive(
                title: Text(s.pickUpReminders),
                value: state.pickUpReminders,
                onChanged: (v) => _turn(v, () => state.setReminders(pickUp: v)),
              ),
              PopupMenuButton<int>(
                enabled: state.pickUpReminders,
                tooltip: '',
                position: PopupMenuPosition.under,
                offset: const Offset(1000, 0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onSelected: (d) => state.setReminders(days: d),
                itemBuilder: (_) => [
                  for (final d in _days)
                    PopupMenuItem(
                      value: d,
                      child: Row(
                        children: [
                          SizedBox(width: 24, child: d == state.pickUpDays ? const Icon(AppIcons.check, size: 16) : null),
                          Text(s.days(d)),
                        ],
                      ),
                    ),
                ],
                child: ListTile(
                  enabled: state.pickUpReminders,
                  title: Text(s.remindAfter),
                  trailing: Text(s.days(state.pickUpDays), style: quiet),
                ),
              ),
            ],
          ),
          GroupedSection(
            children: [
              SwitchListTile.adaptive(
                title: Text(s.missingReminders),
                subtitle: Text(s.missingRemindersHint),
                value: state.missingReminders,
                onChanged: (v) => _turn(v, () => state.setReminders(missing: v)),
              ),
              SwitchListTile.adaptive(
                title: Text(s.hamperReminders),
                subtitle: Text(s.hamperRemindersHint(Reminders.fullHamper)),
                value: state.hamperReminders,
                onChanged: (v) => _turn(v, () => state.setReminders(hamper: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Offered once, right after the first load goes out: the moment a
/// reminder makes sense. It shows what one looks like.
class ReminderOffer extends StatelessWidget {
  final LaundryBatch load;

  const ReminderOffer({super.key, required this.load});

  static Future<void> maybeShow(BuildContext context, WardrobeState state, LaundryBatch load) async {
    if (!Reminders.supported || state.remindersOffered || state.anyReminders) return;
    state.setRemindersOffered();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => ReminderOffer(load: load)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = AppScope.read(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Explainer(
      art: Explainer.disc(context, AppIcons.reminder),
      title: s.knowWhenTitle,
      body: s.knowWhenBody,
      extra: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: context.palette.tile, borderRadius: BorderRadius.circular(22)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRSuperellipse(
              borderRadius: BorderRadius.circular(9),
              child: Image.asset(
                dark ? 'assets/brand/app_icon_dark.png' : 'assets/brand/app_icon.png',
                width: 38,
                height: 38,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.pickUpTitle, style: context.text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    s.pickUpBody(s.loadName(load), load.laundromatName, state.pickUpDays),
                    style: context.text.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      primary: s.continueLabel,
      onPrimary: () async {
        final navigator = Navigator.of(context);
        final ok = await Reminders.phone?.ask() ?? false;
        if (ok) state.setReminders(pickUp: true, missing: true);
        if (navigator.mounted) navigator.pop();
      },
    );
  }
}
