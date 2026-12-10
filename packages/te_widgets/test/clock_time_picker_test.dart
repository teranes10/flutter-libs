import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: TAppTheme.defaultTheme().lightTheme,
      home: Scaffold(body: Center(child: SizedBox(width: 420, height: 320, child: child))),
    );

Finder get _dial => find.byWidgetPredicate((w) => w is GestureDetector && w.onTapUp != null && w.onPanStart != null);

void main() {
  testWidgets('tapping the 9 on the dial picks 9 and keeps PM', (tester) async {
    TimeOfDay? picked;
    await tester.pumpWidget(_wrap(TClockTimePicker(
      initialTime: const TimeOfDay(hour: 18, minute: 34),
      onTimeChanged: (t) => picked = t,
    )));
    final r = tester.getRect(_dial);
    final radius = r.shortestSide / 2;
    await tester.tapAt(r.center - Offset(radius - 28, 0));
    await tester.pump();
    expect(picked, const TimeOfDay(hour: 21, minute: 34));
  });

  testWidgets('the dial is out of the semantics tree and ignores a semantic tap (it would land on the centre, always 6 o\'clock)',
      (tester) async {
    TimeOfDay? picked;
    await tester.pumpWidget(_wrap(TClockTimePicker(
      initialTime: const TimeOfDay(hour: 18, minute: 34),
      onTimeChanged: (t) => picked = t,
    )));
    final dial = tester.widget<GestureDetector>(_dial);
    expect(dial.excludeFromSemantics, isTrue, reason: 'a web click with semantics on must reach the dial as a pointer event');
    // What Flutter sends for a semantic tap: the centre, kind unknown.
    dial.onTapUp!(TapUpDetails(kind: PointerDeviceKind.unknown, globalPosition: tester.getCenter(_dial)));
    await tester.pump();
    expect(picked, isNull);
  });

  testWidgets('the clock follows a new initial time from its host', (tester) async {
    var time = const TimeOfDay(hour: 9, minute: 15);
    late StateSetter setOuter;
    await tester.pumpWidget(_wrap(StatefulBuilder(builder: (context, setState) {
      setOuter = setState;
      return TClockTimePicker(initialTime: time, onTimeChanged: (_) {});
    })));
    expect(find.text('09'), findsOneWidget);
    setOuter(() => time = const TimeOfDay(hour: 14, minute: 40));
    await tester.pump();
    expect(find.text('02'), findsOneWidget);
    expect(find.text('40'), findsWidgets);
  });
}
