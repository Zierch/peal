import 'package:flutter/material.dart';

import 'db.dart';
import 'model.dart';
import 'notifications.dart';
import 'prefs.dart';
import 'theme.dart';
import 'widgets.dart';

class EditPage extends StatefulWidget {
  const EditPage({
    super.key,
    required this.db,
    required this.notifier,
    required this.prefs,
    this.reminder,
  });

  final ReminderDb db;
  final Notifier notifier;
  final Prefs prefs;
  final Reminder? reminder;

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late int _hour;
  late int _minute;
  late RepeatRule _rule;
  late Set<int> _days;
  late int _interval;
  late bool _vibrate;
  late int _snooze;
  String? _sound;

  bool get _isNew => widget.reminder == null;

  @override
  void initState() {
    super.initState();
    final r = widget.reminder;
    _title = TextEditingController(text: r?.title ?? '');
    _note = TextEditingController(text: r?.note ?? '');
    _hour = r?.hour ?? 7;
    _minute = r?.minute ?? 0;
    _rule = r?.repeatRule ?? RepeatRule.once;
    _days = r?.weekdays.isNotEmpty == true ? {...r!.weekdays} : {1};
    _interval = r?.intervalMinutes ?? 30;
    _vibrate = r?.vibrate ?? widget.prefs.defaultVibrate;
    _snooze = r?.snoozeMinutes ?? widget.prefs.defaultSnooze;
    _sound = r?.sound;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked == null) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Give the reminder a title first.')),
      );
      return;
    }

    final reminder = Reminder(
      id: widget.reminder?.id,
      title: title,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      hour: _hour,
      minute: _minute,
      repeatRule: _rule,
      repeatArg: switch (_rule) {
        RepeatRule.weekly => (_days.toList()..sort()).join(','),
        RepeatRule.interval => '$_interval',
        _ => null,
      },
      sound: _sound,
      vibrate: _vibrate,
      snoozeMinutes: _snooze,
      enabled: widget.reminder?.enabled ?? true,
      createdAt: widget.reminder?.createdAt ?? 0,
    );

    if (_isNew) {
      await widget.db.insert(reminder);
    } else {
      await widget.db.update(reminder);
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final id = widget.reminder?.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete reminder?'),
        content: Text('"${widget.reminder!.title}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.db.delete(id);
    // The row is gone, so the reschedule on the home screen can no longer find
    // its alarm ids — drop them here.
    await widget.notifier.forget(id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hint = switch (_rule) {
      RepeatRule.once => 'Fires once, then stays in the list',
      RepeatRule.daily => 'Every day, weekends included',
      RepeatRule.weekly => 'On the days above',
      RepeatRule.interval => 'Repeats every $_interval minutes from $_timeLabel',
    };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text('Back', style: TextStyle(color: c.sec)),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _save,
                    child: Text(
                      'Save',
                      style: TextStyle(
                        color: c.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  TextField(
                    controller: _title,
                    autofocus: _isNew,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                    decoration: InputDecoration(
                      hintText: 'New reminder',
                      hintStyle: TextStyle(color: c.mutedInk),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Divider(color: c.border, height: 1),
                  const SizedBox(height: 16),
                  const SectionLabel('Note'),
                  TextField(
                    controller: _note,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(fontSize: 13.5, color: c.ink),
                    decoration: InputDecoration(
                      hintText: 'Optional details',
                      hintStyle: TextStyle(fontSize: 13.5, color: c.mutedInk),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: 28),

                  const SectionLabel('Time'),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        _timeLabel,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                          height: 1.1,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _pickTime,
                        child: Text(
                          'Change',
                          style: TextStyle(
                            color: c.accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  const SectionLabel('Repeat'),
                  _Segmented(
                    options: const ['Once', 'Daily', 'Weekly', 'Interval'],
                    selected: _rule.index,
                    onSelected: (index) =>
                        setState(() => _rule = RepeatRule.values[index]),
                  ),
                  if (_rule == RepeatRule.weekly) ...[
                    const SizedBox(height: 12),
                    _DayPicker(
                      selected: _days,
                      onChanged: (days) => setState(() => _days = days),
                    ),
                  ],
                  if (_rule == RepeatRule.interval) ...[
                    const SizedBox(height: 12),
                    _Stepper(
                      label: '$_interval minutes',
                      onMinus: () => setState(
                          () => _interval = (_interval - 5).clamp(5, 720)),
                      onPlus: () => setState(
                          () => _interval = (_interval + 5).clamp(5, 720)),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      hint,
                      style: TextStyle(fontSize: 12, color: c.sec),
                    ),
                  ),
                  const SizedBox(height: 28),

                  const SectionLabel('Sound & vibration'),
                  GroupCard(
                    children: [
                      SettingRow(
                        label: 'Sound',
                        value: _sound == null
                            ? 'System default'
                            : _sound!,
                        onTap: null,
                      ),
                      SettingRow(
                        label: 'Vibration',
                        onTap: () => setState(() => _vibrate = !_vibrate),
                        trailing: PealToggle(
                          value: _vibrate,
                          onChanged: (value) => setState(() => _vibrate = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  const SectionLabel('Snooze'),
                  _Stepper(
                    label: '$_snooze minutes',
                    onMinus: () => setState(
                        () => _snooze = (_snooze - 1).clamp(1, 60)),
                    onPlus: () => setState(
                        () => _snooze = (_snooze + 1).clamp(1, 60)),
                  ),
                  const SizedBox(height: 32),

                  SizedBox(
                    height: 56,
                    child: FilledButton(
                      onPressed: _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: c.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Save reminder',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (!_isNew) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: _delete,
                        child: Text(
                          'Delete reminder',
                          style: TextStyle(color: c.mutedInk),
                        ),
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

  String get _timeLabel => formatTime(_hour, _minute);
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? c.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    options[i],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: i == selected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: i == selected ? c.onAccent : c.sec,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.selected, required this.onChanged});

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  static const _names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (var day = 1; day <= 7; day++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: GestureDetector(
                onTap: () {
                  final next = {...selected};
                  if (!next.remove(day)) next.add(day);
                  if (next.isNotEmpty) onChanged(next);
                },
                child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected.contains(day) ? c.accent : c.card,
                    borderRadius: BorderRadius.circular(9),
                    border: selected.contains(day)
                        ? null
                        : Border.all(color: c.border),
                  ),
                  child: Text(
                    _names[day - 1],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected.contains(day) ? c.onAccent : c.sec,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: c.ink,
              ),
            ),
          ),
          _RoundButton(
            icon: Icons.remove,
            background: c.muted,
            foreground: c.sec,
            onTap: onMinus,
          ),
          const SizedBox(width: 8),
          _RoundButton(
            icon: Icons.add,
            background: c.accentSoft,
            foreground: c.accent,
            onTap: onPlus,
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: background, shape: BoxShape.circle),
          child: Icon(icon, size: 18, color: foreground),
        ),
      );
}