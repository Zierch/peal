import 'package:flutter/material.dart';

import 'model.dart';
import 'theme.dart';

/// The small pieces both screens draw: a card, the pill toggle from the mockup,
/// a section label and a settings row.
class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.onTap,
    required this.onToggle,
  });

  final Reminder reminder;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = reminder.enabled;
    final ink = on ? c.ink : c.mutedInk;
    final sec = on ? c.sec : c.mutedInk;

    return Material(
      color: on ? c.card : c.muted,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: on ? Border.all(color: c.border) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                reminder.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              if (reminder.note != null && reminder.note!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  reminder.note!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: sec),
                ),
              ],
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatTime(reminder.hour, reminder.minute),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: on ? c.accent : c.mutedInk,
                          ),
                        ),
                        Text(
                          repeatLabel(reminder),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: sec),
                        ),
                      ],
                    ),
                  ),
                  PealToggle(value: on, onChanged: (_) => onToggle()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PealToggle extends StatelessWidget {
  const PealToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 34,
          height: 20,
          decoration: BoxDecoration(
            color: value ? c.accent : c.trackOff,
            borderRadius: BorderRadius.circular(10),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 16,
              height: 16,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: c.card,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: context.colors.sec,
          ),
        ),
      );
}

class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.label,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: c.ink,
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(height: 2),
                    Text(value!, style: TextStyle(fontSize: 11.5, color: c.sec)),
                  ],
                ],
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right, size: 20, color: c.sec),
          ],
        ),
      ),
    );
  }
}

/// Wraps rows in the rounded card the mockup uses.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(height: 1, thickness: 1, indent: 18, endIndent: 18,
                  color: c.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

String formatTime(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

String repeatLabel(Reminder reminder) {
  switch (reminder.repeatRule) {
    case RepeatRule.once:
      return 'Once';
    case RepeatRule.daily:
      return 'Daily';
    case RepeatRule.weekly:
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final days = reminder.weekdays.toList()..sort();
      if (days.length == 7) return 'Every day';
      return days.map((d) => names[d - 1]).join(', ');
    case RepeatRule.interval:
      final minutes = reminder.intervalMinutes;
      return minutes == null ? 'Interval' : 'Every $minutes min';
  }
}