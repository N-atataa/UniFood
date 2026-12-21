import 'package:flutter_test/flutter_test.dart';
import 'package:unifood/utils/display_format.dart';

void main() {
  test('formats opening hours without changing stored values', () {
    expect(formatClock('00:00'), '12:00 AM');
    expect(formatClock('08:05'), '8:05 AM');
    expect(formatClock('12:00'), '12:00 PM');
    expect(formatClock('18:30'), '6:30 PM');
    expect(formatHours('08:00', '20:00'), '8:00 AM – 8:00 PM');
    expect(formatClock('invalid'), 'invalid');
  });

  test('uses the same reference format for both roles', () {
    expect(orderDisplayReference('aBc123dEf45'), 'UF-ABC123DE');
    expect(orderDisplayReference('abc'), 'UF-ABC');
  });
}
