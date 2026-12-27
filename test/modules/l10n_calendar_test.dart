import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/l10n_calendar/calendar_grid_service.dart';
import 'package:shamsi_date/shamsi_date.dart';

void main() {
  group('AppDateFormatter', () {
    test('localizes digits and formats Jalali dates in Persian mode', () {
      final date = DateTime(2026, 12, 27);
      expect(AppDateFormatter.formatNumericDate(date, 'fa'), '۱۴۰۵/۱۰/۰۶');
      expect(AppDateFormatter.formatShortDate(date, 'fa'), '۶ دی');
      expect(AppDateFormatter.formatMonthYear(date, 'fa'), 'دی ۱۴۰۵');
    });

    test('formats Gregorian dates in English mode', () {
      final date = DateTime(2026, 12, 27);
      expect(AppDateFormatter.formatNumericDate(date, 'en'), '2026-12-27');
      expect(AppDateFormatter.formatShortDate(date, 'en'), 'Dec 27');
      expect(AppDateFormatter.formatMonthYear(date, 'en'), 'December 2026');
    });
  });

  group('CalendarGridService', () {
    test('builds 100% Jalali month grid with Saturday-first headers', () {
      // Esfand 1403 is a Jalali leap year (30 days); Esfand 1405 is non-leap (29 days)
      final esfand1403 = Jalali(1403, 12, 10).toDateTime();
      final leapGrid = CalendarGridService.buildMonthGrid(
        anchorDate: esfand1403,
        lang: 'fa',
      );
      expect(leapGrid.headerTitle, 'اسفند ۱۴۰۳');
      expect(leapGrid.weekdayHeaders.first, 'ش');
      expect(leapGrid.days.length, 30);
      expect(leapGrid.days.last.displayNumber, '۳۰');

      final esfand1405 = Jalali(1405, 12, 5).toDateTime();
      final normalGrid = CalendarGridService.buildMonthGrid(
        anchorDate: esfand1405,
        lang: 'fa',
      );
      expect(normalGrid.days.length, 29);
    });

    test('shifts Jalali months across year boundaries cleanly', () {
      final esfand1405 = Jalali(1405, 12, 15).toDateTime();
      final farvardin1406 = CalendarGridService.shiftMonth(
        anchorDate: esfand1405,
        deltaMonths: 1,
        lang: 'fa',
      );
      final jNext = Jalali.fromDateTime(farvardin1406);
      expect(jNext.year, 1406);
      expect(jNext.month, 1);
      expect(jNext.day, 1);
    });

    test('builds Gregorian month grid in English mode', () {
      final dec2026 = DateTime(2026, 12, 27);
      final grid = CalendarGridService.buildMonthGrid(
        anchorDate: dec2026,
        lang: 'en',
      );
      expect(grid.headerTitle, 'December 2026');
      expect(grid.weekdayHeaders.first, 'Sun');
      expect(grid.days.length, 31);
    });
  });

  group('AppLocalizations', () {
    test('returns Persian and English labels accurately', () {
      const fa = AppLocalizations('fa');
      const en = AppLocalizations('en');
      expect(fa.isPersian, isTrue);
      expect(en.isPersian, isFalse);
      expect(fa.tabDashboard, 'داشبورد اهداف');
      expect(en.tabDashboard, 'Dashboard');
    });
  });
}
