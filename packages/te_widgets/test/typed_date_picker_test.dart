import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:te_widgets/te_widgets.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget field) => tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Column(children: [field, const TextField(key: ValueKey('other'))])),
      ));

  Finder input() => find.byType(TextField).first;
  String text(WidgetTester tester) => tester.widget<TextField>(input()).controller!.text;

  Future<void> blur(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('other')));
    await tester.pumpAndSettle();
  }

  test('parse takes only complete dates that exist', () {
    expect(TDateTimeFormatType.date.parse('29/02/2028'), DateTime(2028, 2, 29));
    expect(TDateTimeFormatType.date.parse('31/02/2028'), isNull);
    expect(TDateTimeFormatType.date.parse('12/MM/YYYY'), isNull);
    expect(TDateTimeFormatType.dateTime.parse('05/03/2028 14:30'), DateTime(2028, 3, 5, 14, 30));
    expect(TDateTimeFormatType.dateTime.parse('05/03/2028 HH:MM'), isNull);
  });

  testWidgets('a typed date is the value; tapping the text does not open the picker', (tester) async {
    DateTime? value;
    await pump(tester, TDatePicker(label: 'Date', onValueChanged: (v) => value = v));
    await tester.tap(input());
    await tester.pumpAndSettle();
    expect(find.byType(TCalendarPicker), findsNothing);
    await tester.enterText(input(), '15062028');
    await tester.pump();
    expect(text(tester), '15/06/2028');
    expect(value, DateTime(2028, 6, 15));
  });

  testWidgets('a typed date and time is the value', (tester) async {
    DateTime? value;
    await pump(tester, TDateTimePicker(label: 'When', onValueChanged: (v) => value = v));
    await tester.enterText(input(), '150620280945');
    await tester.pump();
    expect(value, DateTime(2028, 6, 15, 9, 45));
  });

  testWidgets('the calendar icon opens the picker', (tester) async {
    await pump(tester, const TDatePicker(label: 'Date'));
    await tester.tap(find.bySemanticsLabel('Open calendar'));
    await tester.pumpAndSettle();
    expect(find.byType(TCalendarPicker), findsOneWidget);
  });

  testWidgets('a date that does not exist gives no value and an error on blur', (tester) async {
    DateTime? value;
    await pump(tester, TDatePicker(label: 'Date', onValueChanged: (v) => value = v));
    await tester.enterText(input(), '31022028');
    await blur(tester);
    expect(value, isNull);
    expect(find.textContaining('Enter a valid date'), findsOneWidget);
  });

  testWidgets('a typed date before firstDate is refused', (tester) async {
    DateTime? value;
    await pump(tester, TDatePicker(label: 'Date', firstDate: DateTime(2028, 6, 10), onValueChanged: (v) => value = v));
    await tester.enterText(input(), '09062028');
    await blur(tester);
    expect(value, isNull);
    expect(find.textContaining('on or after 10/06/2028'), findsOneWidget);
  });

  testWidgets('a value from outside shows in the typed format', (tester) async {
    await pump(tester, TDateTimePicker(label: 'When', value: DateTime(2028, 6, 15, 9, 5)));
    await tester.pumpAndSettle();
    expect(text(tester), '15/06/2028 09:05');
  });

  testWidgets('a custom format stays picker only', (tester) async {
    await pump(tester, TDatePicker(label: 'Date', format: DateFormat('d MMM yyyy')));
    expect(tester.widget<TextField>(input()).readOnly, isTrue);
  });
}
