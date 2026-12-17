import 'package:flauncher/widgets/settings/date_time_format_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en_US'));

  test('dotted date presets (#221) print the example shown in the list', () {
    final date = DateTime(2026, 12, 18);
    for (final format in ['dd.MM.y', 'E, dd.MM.y']) {
      final example = dateFormatPresets.firstWhere((p) => p.$1 == format).$2;
      expect(DateFormat(format, 'en_US').format(date), example);
    }
  });
}
