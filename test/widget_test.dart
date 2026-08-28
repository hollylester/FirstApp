import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_mood/main.dart';

void main() {
  test('moon phase calculation returns valid data', () {
    final phase = MoonPhase.forDate(DateTime(2026, 8, 28));
    expect(phase.name, isNotEmpty);
    expect(phase.progress, inInclusiveRange(0, 1));
    expect(phase.daysToFull, inInclusiveRange(0, 30));
  });
}
