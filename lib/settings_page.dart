import 'package:flutter/material.dart';

import 'battery_guide.dart';
import 'notifications.dart';
import 'prefs.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.notifier,
    required this.prefs,
  });

  final Notifier notifier;
  final Prefs prefs;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late bool _vibrate = widget.prefs.defaultVibrate;
  late int _snooze = widget.prefs.defaultSnooze;

  Future<void> _test() async {
    final scheduled = await widget.notifier.test();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(scheduled
            ? 'Notification scheduled. Lock the screen and wait.'
            : 'Could not schedule — allow alarms & reminders.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Back', style: TextStyle(color: c.sec)),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Settings',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 24),
            GroupCard(
              children: [
                SettingRow(
                  label: 'Battery & notification guide',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          BatteryGuidePage(notifier: widget.notifier),
                    ),
                  ),
                ),
                SettingRow(
                  label: 'Test notification',
                  value: 'Fires in 5 seconds',
                  onTap: _test,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionLabel('New reminders start with'),
            GroupCard(
              children: [
                const SettingRow(
                  label: 'Sound',
                  value: 'System default',
                  trailing: SizedBox.shrink(),
                ),
                SettingRow(
                  label: 'Vibration',
                  onTap: () async {
                    setState(() => _vibrate = !_vibrate);
                    await widget.prefs.setDefaultVibrate(_vibrate);
                  },
                  trailing: PealToggle(
                    value: _vibrate,
                    onChanged: (value) async {
                      setState(() => _vibrate = value);
                      await widget.prefs.setDefaultVibrate(value);
                    },
                  ),
                ),
                SettingRow(
                  label: 'Snooze',
                  value: '$_snooze minutes',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StepButton(
                        icon: Icons.remove,
                        onTap: () async {
                          final next = (_snooze - 1).clamp(1, 60);
                          setState(() => _snooze = next);
                          await widget.prefs.setDefaultSnooze(next);
                        },
                      ),
                      const SizedBox(width: 8),
                      _StepButton(
                        icon: Icons.add,
                        accent: true,
                        onTap: () async {
                          final next = (_snooze + 1).clamp(1, 60);
                          setState(() => _snooze = next);
                          await widget.prefs.setDefaultSnooze(next);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            GroupCard(
              children: const [
                SettingRow(label: 'Version', value: '0.1.0'),
                SettingRow(label: 'Data', value: 'Stored on this device'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: accent ? c.accentSoft : c.muted,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: accent ? c.accent : c.sec),
      ),
    );
  }
}