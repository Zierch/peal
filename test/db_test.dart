import 'package:flutter_test/flutter_test.dart';
import 'package:peal/db.dart';
import 'package:peal/model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late ReminderDb db;

  setUp(() async {
    db = await ReminderDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => db.close());

  test('insert fills the id and createdAt', () async {
    final saved = await db.insert(
      const Reminder(title: 'Take medicine', hour: 7, minute: 0),
    );

    expect(saved.id, isNotNull);
    expect(saved.createdAt, isNot(0));
  });

  test('all() orders by time of day', () async {
    await db.insert(const Reminder(title: 'Evening', hour: 20, minute: 0));
    await db.insert(const Reminder(title: 'Morning', hour: 7, minute: 30));

    final list = await db.all();

    expect(list.map((r) => r.title), ['Morning', 'Evening']);
  });

  test('weekly repeat survives the round trip', () async {
    final saved = await db.insert(const Reminder(
      title: 'Standup',
      hour: 9,
      minute: 30,
      repeatRule: RepeatRule.weekly,
      repeatArg: '1,3,5',
    ));

    final loaded = await db.byId(saved.id!);

    expect(loaded!.repeatRule, RepeatRule.weekly);
    expect(loaded.weekdays, {1, 3, 5});
    expect(loaded.intervalMinutes, isNull);
  });

  test('update replaces every field', () async {
    final saved = await db.insert(
      const Reminder(title: 'Workout', hour: 18, minute: 0),
    );

    final changed = await db.update(saved.copyWith(
      title: 'Workout longer',
      minute: 45,
      repeatRule: RepeatRule.interval,
      repeatArg: '30',
    ));

    expect(changed, 1);
    final loaded = await db.byId(saved.id!);
    expect(loaded!.title, 'Workout longer');
    expect(loaded.minute, 45);
    expect(loaded.intervalMinutes, 30);
  });

  test('setEnabled hides a reminder from enabled()', () async {
    final saved = await db.insert(
      const Reminder(title: 'Pay rent', hour: 20, minute: 0),
    );

    await db.setEnabled(saved.id!, false);

    expect(await db.enabled(), isEmpty);
    expect(await db.all(), hasLength(1));
  });

  test('delete removes the row', () async {
    final saved = await db.insert(
      const Reminder(title: 'Temporary', hour: 12, minute: 0),
    );

    expect(await db.delete(saved.id!), 1);
    expect(await db.byId(saved.id!), isNull);
  });

  test('once and daily carry no argument', () async {
    final once = await db.insert(
      const Reminder(title: 'Once', hour: 8, minute: 0),
    );
    final daily = await db.insert(const Reminder(
      title: 'Daily',
      hour: 8,
      minute: 0,
      repeatRule: RepeatRule.daily,
    ));

    expect((await db.byId(once.id!))!.weekdays, isEmpty);
    expect((await db.byId(daily.id!))!.intervalMinutes, isNull);
    expect((await db.byId(daily.id!))!.repeatRule, RepeatRule.daily);
  });
}