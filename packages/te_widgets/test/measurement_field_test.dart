import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

enum _Len { cm, m }

void main() {
  group('DimensionsInputFormatter', () {
    String n(String raw, {bool deleting = false}) => DimensionsInputFormatter.normalise(raw, deleting: deleting);

    test('any non-number between values becomes the separator; at most three values', () {
      expect(n('40x30*25'), '40 × 30 × 25');
      expect(n('40 30, 25 10'), '40 × 30 × 25');
      expect(n('1.2.3'), '1.23');
    });

    test('a separator typed after a value opens the next slot, backspace removes it', () {
      expect(n('40x'), '40 × ');
      expect(n('40 × 30 ×', deleting: true), '40 × 30');
      expect(n('40 × 30 × 25x'), '40 × 30 × 25');
    });

    test('parse needs every value; format trims .0 and is empty while one is missing', () {
      expect(DimensionsInputFormatter.parse('40 × 30 × 25.5'), [40, 30, 25.5]);
      expect(DimensionsInputFormatter.parse('40 × 30'), isNull);
      expect(DimensionsInputFormatter.parse('2 × 3', count: 2), [2, 3]);
      expect(DimensionsInputFormatter.format([40.0, 30, 0.25]), '40 × 30 × 0.25');
      expect(DimensionsInputFormatter.format([40, null, 1]), '');
    });

    testWidgets('in a text field the typed text is rewritten as the user goes', (tester) async {
      final c = TextEditingController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: TextField(controller: c, inputFormatters: [DimensionsInputFormatter()])),
      ));
      await tester.enterText(find.byType(TextField), '40x30x25');
      expect(c.text, '40 × 30 × 25');
    });
  });

  testWidgets('TUnitDropdown shows the unit, lists them in a TDropdown and reports a new one', (tester) async {
    var unit = _Len.cm;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: StatefulBuilder(
            builder: (context, setState) => TUnitDropdown<_Len>(
              value: unit,
              units: _Len.values,
              label: (u) => u.name,
              onChanged: (u) => setState(() => unit = u),
            ),
          ),
        ),
      ),
    ));
    expect(find.text('cm'), findsOneWidget);
    await tester.tap(find.text('cm'));
    await tester.pumpAndSettle();
    expect(find.byType(TDropdown), findsOneWidget);
    await tester.tap(find.text('m').last);
    await tester.pumpAndSettle();
    expect(unit, _Len.m);
    expect(find.text('m'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
