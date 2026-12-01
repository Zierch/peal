import 'package:flutter/material.dart';

import 'notifications.dart';
import 'theme.dart';
import 'widgets.dart';

/// The five HyperOS steps that decide whether an alarm actually fires while the
/// screen is off. Shown once on first launch and from Settings.
class BatteryGuidePage extends StatelessWidget {
  const BatteryGuidePage({super.key});

  static const steps = <(String, String)>[
    ('Open Settings › Apps › Peal', 'Find Peal in the app list'),
    ('Turn on Autostart', 'Restores alarms after a reboot'),
    ('Battery saver: No restrictions',
        'HyperOS kills alarms when the screen is off'),
    ('Lock Peal in recents', 'Pull the card down, tap the lock icon'),
    ('Allow Alarms & reminders', 'Settings › Apps › Special access'),
  ];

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
              'Battery guide',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'HyperOS stops apps in the background. These five steps keep '
              'alarms firing while the screen is off.',
              style: TextStyle(fontSize: 12.5, height: 1.45, color: c.sec),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 16,
                        thickness: 1,
                        indent: 54,
                        endIndent: 18,
                        color: c.border,
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.accentSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  steps[i].$1,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: c.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  steps[i].$2,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: c.sec,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.notifier});

  final Notifier notifier;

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
                        builder: (_) => const BatteryGuidePage()),
                  ),
                ),
                SettingRow(
                  label: 'Test notification',
                  value: 'Fires in 5 seconds',
                  onTap: () async {
                    final scheduled = await notifier.test();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(scheduled
                            ? 'Notification scheduled. Lock the screen and wait.'
                            : 'Could not schedule — allow alarms & reminders.'),
                      ),
                    );
                  },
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