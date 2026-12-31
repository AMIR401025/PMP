import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/app/widgets/apple_date_picker_sheet.dart';
import 'package:pmpp/app/widgets/pin_lock_screen.dart';
import 'package:pmpp/core/theme/app_theme.dart';
import 'package:shamsi_date/shamsi_date.dart';

void main() {
  Widget wrapApp({required String lang, required Widget child}) {
    return MaterialApp(
      locale: Locale(lang),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: child,
    );
  }

  testWidgets('AppleDatePickerSheet renders 100% Jalali month in Persian mode',
      (tester) async {
    DateTime? picked;
    final dec27 = DateTime(2026, 12, 27); // 6 Dey 1405

    await tester.pumpWidget(
      wrapApp(
        lang: 'fa',
        child: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                picked = await AppleDatePickerSheet.show(
                  ctx,
                  initialDate: dec27,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('دی ۱۴۰۵'), findsOneWidget);
    expect(find.text('ش'), findsOneWidget);

    // Select 15 Dey 1405 -> save
    await tester.tap(find.text('۱۵'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    final j = Jalali.fromDateTime(picked!);
    expect(j.year, 1405);
    expect(j.month, 10);
    expect(j.day, 15);
  });

  testWidgets('AppleDatePickerSheet preserves Jalali date and exact 24h time on iPhone XS size',
      (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    DateTime? picked;
    final dec27 = DateTime(2026, 12, 27, 9, 15); // 6 Dey 1405 09:15

    await tester.pumpWidget(
      wrapApp(
        lang: 'fa',
        child: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                picked = await AppleDatePickerSheet.show(
                  ctx,
                  initialDate: dec27,
                  includeTime: true,
                );
              },
              child: const Text('OpenTime'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OpenTime'));
    await tester.pumpAndSettle();

    // Select 15 Dey 1405 and tap quick time 18:00
    await tester.tap(find.text('۱۵').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('۱۸:۰۰'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    final j = Jalali.fromDateTime(picked!);
    expect(j.year, 1405);
    expect(j.month, 10);
    expect(j.day, 15);
    expect(picked!.hour, 18);
    expect(picked!.minute, 0);
  });

  testWidgets('PinLockScreen rejects wrong PIN and accepts matching PIN',
      (tester) async {
    var unlocked = false;

    await tester.pumpWidget(
      wrapApp(
        lang: 'fa',
        child: PinLockScreen(
          title: 'رمز ورود را وارد کنید',
          onPinCompleted: (pin) async {
            if (pin == '1234') {
              unlocked = true;
              return true;
            }
            return false;
          },
        ),
      ),
    );

    // Wrong PIN: 9999
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('۹'));
    }
    await tester.pumpAndSettle();
    expect(unlocked, isFalse);
    expect(find.text('رمز اشتباه است'), findsOneWidget);

    // Correct PIN: 1234
    await tester.tap(find.text('۱'));
    await tester.tap(find.text('۲'));
    await tester.tap(find.text('۳'));
    await tester.tap(find.text('۴'));
    await tester.pumpAndSettle();
    expect(unlocked, isTrue);
  });
}
