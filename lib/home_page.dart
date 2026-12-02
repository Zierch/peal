import 'package:flutter/material.dart';

import 'battery_guide.dart';
import 'db.dart';
import 'edit_page.dart';
import 'model.dart';
import 'notifications.dart';
import 'prefs.dart';
import 'settings_page.dart';
import 'theme.dart';
import 'widgets.dart';

enum _Filter { all, today, weekly, off }

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.db,
    required this.notifier,
    required this.prefs,
  });

  final ReminderDb db;
  final Notifier notifier;
  final Prefs prefs;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Reminder> _reminders = const [];
  _Filter _filter = _Filter.all;
  bool _loading = true;
  bool _exact = true;

  @override
  void initState() {
    super.initState();
    _reload();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRunGuide());
  }

  /// The battery guide is shown once, as a dialog, before anyone trusts the app
  /// with a reminder they cannot afford to miss.
  Future<void> _firstRunGuide() async {
    if (widget.prefs.guideSeen || !mounted) return;
    await showBatteryGuideDialog(
      context,
      notifier: widget.notifier,
      onDone: () => widget.prefs.setGuideSeen(),
    );
  }

  Future<void> _reload() async {
    final rows = await widget.db.all();
    // Every load is also a reschedule: alarms follow the table, so a toggle, an
    // edit or a delete never leaves a stale alarm behind.
    await widget.notifier.sync(rows);
    // Without this grant Android accepts the alarm but fires it in a window up
    // to an hour late. Worth a banner, not a silent downgrade.
    final exact = await widget.notifier.canScheduleExact();
    if (!mounted) return;
    setState(() {
      _reminders = rows;
      _loading = false;
      _exact = exact;
    });
  }

  List<Reminder> get _visible {
    switch (_filter) {
      case _Filter.all:
        return _reminders;
      case _Filter.today:
        final weekday = DateTime.now().weekday;
        return _reminders
            .where((r) => r.enabled)
            .where((r) =>
                r.repeatRule == RepeatRule.once ||
                r.repeatRule == RepeatRule.daily ||
                r.repeatRule == RepeatRule.interval ||
                r.weekdays.contains(weekday))
            .toList();
      case _Filter.weekly:
        return _reminders
            .where((r) => r.repeatRule == RepeatRule.weekly)
            .toList();
      case _Filter.off:
        return _reminders.where((r) => !r.enabled).toList();
    }
  }

  Future<void> _openEditor([Reminder? reminder]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditPage(
          db: widget.db,
          notifier: widget.notifier,
          prefs: widget.prefs,
          reminder: reminder,
        ),
      ),
    );
    if (changed == true) await _reload();
  }

  Future<void> _toggle(Reminder reminder) async {
    await widget.db.setEnabled(reminder.id!, !reminder.enabled);
    await _reload();
  }

  Future<void> _openGuide() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BatteryGuidePage(notifier: widget.notifier),
      ),
    );
    await _reload();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          notifier: widget.notifier,
          prefs: widget.prefs,
        ),
      ),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final items = _visible;
    final activeCount = _reminders.where((r) => r.enabled).length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _reload,
          color: c.accent,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Peal',
                                  style: TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _loading
                                      ? 'Loading'
                                      : '$activeCount active '
                                          '${activeCount == 1 ? 'reminder' : 'reminders'}',
                                  style: TextStyle(fontSize: 13, color: c.sec),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: _openSettings,
                            tooltip: 'Settings',
                            icon: Icon(Icons.more_horiz, color: c.sec),
                            style: IconButton.styleFrom(
                              backgroundColor: c.card,
                              side: BorderSide(color: c.border),
                              minimumSize: const Size(36, 36),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (!_exact) ...[
                        _ExactBanner(onTap: _openGuide),
                        const SizedBox(height: 12),
                      ],
                      _SearchField(onTap: () {}),
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterChip(
                              label: 'All',
                              active: _filter == _Filter.all,
                              onTap: () => setState(() => _filter = _Filter.all),
                            ),
                            _FilterChip(
                              label: 'Today',
                              active: _filter == _Filter.today,
                              onTap: () => setState(() => _filter = _Filter.today),
                            ),
                            _FilterChip(
                              label: 'Weekly',
                              active: _filter == _Filter.weekly,
                              onTap: () => setState(() => _filter = _Filter.weekly),
                            ),
                            _FilterChip(
                              label: 'Off',
                              active: _filter == _Filter.off,
                              onTap: () => setState(() => _filter = _Filter.off),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              if (items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(filtered: _filter != _Filter.all),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 12,
                      childAspectRatio: 176 / 156,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final reminder = items[index];
                        return ReminderCard(
                          reminder: reminder,
                          onTap: () => _openEditor(reminder),
                          onToggle: () => _toggle(reminder),
                        );
                      },
                      childCount: items.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        tooltip: 'New reminder',
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Shown only while exact alarms are not allowed. Tapping it opens the guide,
/// which holds the request button.
class _ExactBanner extends StatelessWidget {
  const _ExactBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        decoration: BoxDecoration(
          color: c.accentSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.alarm_off, size: 18, color: c.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alarms may be late',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Allow alarms & reminders to fire on time.',
                    style: TextStyle(fontSize: 11.5, color: c.sec),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: c.accent),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.border),
        ),
        child: Text(
          'Search reminders',
          style: TextStyle(fontSize: 14, color: c.sec),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? c.accent : c.card,
            borderRadius: BorderRadius.circular(17),
            border: active ? null : Border.all(color: c.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? c.onAccent : c.sec,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(48, 0, 48, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none, size: 40, color: c.mutedInk),
            const SizedBox(height: 12),
            Text(
              filtered ? 'Nothing here' : 'No reminders yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              filtered
                  ? 'Try another filter.'
                  : 'Tap + to add your first reminder.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: c.sec),
            ),
          ],
        ),
      ),
    );
  }
}