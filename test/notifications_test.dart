import 'package:flutter_test/flutter_test.dart';
import 'package:peal/notifications.dart';

void main() {
  // The three id ranges are hard-coded as 32-bit ints; if they ever overlap a
  // reminder would cancel another reminder's alarm.
  test('notification id ranges never collide', () {
    const reminderCount = 100000;
    final used = <int>{};

    for (var id = 1; id <= reminderCount; id++) {
      final ids = <int>[
        for (var slot = 0; slot <= 7; slot++) slotId(id, slot),
        for (var i = 0; i < 24; i++) intervalId(id, i),
        snoozeId(id),
      ];
      for (final value in ids) {
        expect(value, greaterThan(0),
            reason: 'ids must stay positive for Android');
        expect(used.add(value), isTrue,
            reason: 'id $value was claimed twice (reminder $id)');
      }
    }
  });

  test('ids stay inside the 32-bit range', () {
    expect(snoozeId(100000), lessThan(1 << 31));
    expect(intervalId(100000, 23), lessThan(1 << 31));
    expect(slotId(100000, 7), lessThan(1 << 31));
  });
}