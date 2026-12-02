import 'package:flutter/material.dart';

import 'notifications.dart';
import 'theme.dart';

/// The five HyperOS steps that decide whether an alarm actually fires while the
/// screen is off. Shown as a dialog once on first launch, and as a page from
/// Settings.
const List<(String, String)> guideSteps = [
  ('Open Settings › Apps › Peal', 'Find Peal in the app list'),
  ('Turn on Autostart', 'Restores alarms after a reboot'),
  ('Battery saver: No restrictions',
      'HyperOS kills alarms when the screen is off'),
  ('Lock Peal in recents', 'Pull the card down, tap the lock icon'),
  ('Allow Alarms & reminders', 'Settings › Apps › Special access'),
];

class GuideSteps extends StatelessWidget {
  const GuideSteps({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < guideSteps.length; i++) ...[
            if (i > 0)
              Divider(
                height: compact ? 10 : 16,
                thickness: 1,
                indent: 54,
                endIndent: 18,
                color: c.border,
              ),
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: 18, vertical: compact ? 2 : 4),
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
                          guideSteps[i].$1,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          guideSteps[i].$2,
                          style: TextStyle(fontSize: 11.5, color: c.sec),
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
    );
  }
}

class BatteryGuidePage extends StatelessWidget {
  const BatteryGuidePage({super.key, required this.notifier});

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
            const GuideSteps(),
            const SizedBox(height: 24),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: () => _askExactAlarms(context),
                style: FilledButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: c.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Allow alarms & reminders',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => _test(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.ink,
                  side: BorderSide(color: c.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Test notification now'),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'The test fires a notification in 5 seconds. If nothing shows up, '
              'repeat steps 1–3.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, height: 1.45, color: c.sec),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _askExactAlarms(BuildContext context) async {
    final granted = await notifier.requestExactAlarms();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(granted
            ? 'Exact alarms allowed.'
            : 'Still not allowed — alarms may be delayed.'),
      ),
    );
  }

  Future<void> _test(BuildContext context) async {
    final scheduled = await notifier.test();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(scheduled
            ? 'Notification scheduled. Lock the screen and wait.'
            : 'Could not schedule — allow alarms & reminders.'),
      ),
    );
  }
}

/// One-time dialog on first launch. Same content as the page, so the two never
/// drift apart.
Future<void> showBatteryGuideDialog(
  BuildContext context, {
  required Notifier notifier,
  required VoidCallback onDone,
}) async {
  final c = context.colors;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keep alarms on time',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'HyperOS stops apps in the background. These five steps '
                      'keep alarms firing while the screen is off.',
                      style: TextStyle(fontSize: 12.5, height: 1.45, color: c.sec),
                    ),
                    const SizedBox(height: 16),
                    const GuideSteps(compact: true),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        onDone();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: c.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Got it',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await notifier.requestExactAlarms();
                    },
                    child: Text(
                      'Allow alarms & reminders',
                      style: TextStyle(fontSize: 12.5, color: c.accent),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}