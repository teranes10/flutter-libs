import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' show SemanticsHitTestBehavior;
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

Widget _app(ValueChanged<DateTime?> onChanged) => MaterialApp(
      theme: TAppTheme.defaultTheme().lightTheme,
      home: Scaffold(
        body: Stack(
          children: [
            // What a form has under an open picker (its Save button, another field): on the web a click on the dial must not reach it.
            Positioned.fill(
              top: 80,
              child: ElevatedButton(key: const ValueKey('behind'), onPressed: () {}, child: const SizedBox.shrink()),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 320,
                child: TDateTimePicker(label: 'When', value: DateTime(2026, 12, 11, 18, 34), onValueChanged: onChanged),
              ),
            ),
          ],
        ),
      ),
    );

Finder get _dial => find.byWidgetPredicate((w) => w is GestureDetector && w.onTapUp != null && w.onPanStart != null);

Future<void> _open(WidgetTester tester) async {
  expect(find.text('11/12/2026 18:34'), findsOneWidget);
  await tester.tap(find.byWidgetPredicate((w) => w is TIcon && w.semanticLabel == 'Open date and time picker'));
  await tester.pumpAndSettle();
}

/// The rect of [node] in screen coordinates.
Rect _globalRect(SemanticsNode node) {
  var rect = node.rect;
  for (SemanticsNode? n = node; n != null; n = n.parent) {
    if (n.transform != null) rect = MatrixUtils.transformRect(n.transform!, rect);
  }
  return rect;
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('on a wide screen the calendar and the clock sit side by side, no tabs; a date then an hour sets the value', (tester) async {
    _setSize(tester, const Size(1400, 900));
    DateTime? value;
    await tester.pumpWidget(_app((v) => value = v));
    await _open(tester);

    expect(find.byKey(const ValueKey('date-time-picker-side-by-side')), findsOneWidget);
    expect(find.text('Time'), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('clock-period')), matching: find.text('PM')), findsOneWidget);
    // The flat row sits above the dial.
    expect(tester.getRect(find.text('06')).bottom, lessThan(tester.getRect(_dial).top));

    await tester.tap(find.text('15').first);
    await tester.pumpAndSettle();
    expect(value, DateTime(2026, 12, 15, 18, 34));

    final r = tester.getRect(_dial);
    await tester.tapAt(r.center - Offset(r.shortestSide / 2 - 28, 0)); // 9 o'clock
    await tester.pumpAndSettle();
    expect(value, DateTime(2026, 12, 15, 21, 34));

    await tester.tap(find.byKey(const ValueKey('clock-period'))); // one tap flips PM to AM
    await tester.pumpAndSettle();
    expect(value, DateTime(2026, 12, 15, 9, 34));
    expect(tester.getSize(_dial).width, lessThanOrEqualTo(220));
  });

  testWidgets('on a narrow screen date and time stay on tabs', (tester) async {
    _setSize(tester, const Size(500, 900));
    await tester.pumpWidget(_app((_) {}));
    await _open(tester);
    expect(find.byKey(const ValueKey('date-time-picker-side-by-side')), findsNothing);
    expect(find.text('Time'), findsOneWidget);
  });

  testWidgets(
      'no tappable semantics node covers the dial: on the web a click there would become that node\'s tap (the dismiss barrier closed the picker)',
      (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _setSize(tester, const Size(1400, 900));
    await tester.pumpWidget(_app((_) {}));
    await _open(tester);

    // What the web engine does with a click (ClickDebouncer): the browser hits the topmost semantics element that takes pointer events, a
    // tappable node or an opaque one. A tappable one turns the click into ITS semantic tap; an opaque one lets the pointer events through
    // to the framework, which hit-tests the dial. Nodes are visited in paint order, so the last match is the topmost.
    final centre = tester.getCenter(_dial);
    SemanticsNode? top;
    void visit(SemanticsNode n) {
      final data = n.getSemanticsData();
      final takesPointer = data.hasAction(SemanticsAction.tap) || data.hitTestBehavior == SemanticsHitTestBehavior.opaque;
      if (takesPointer && _globalRect(n).contains(centre)) top = n;
      n.visitChildren((c) {
        visit(c);
        return true;
      });
    }

    visit(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
    expect(top, isNotNull, reason: 'the popup must stand over the page for the browser');
    expect(top!.getSemanticsData().hasAction(SemanticsAction.tap), isFalse,
        reason: 'node ${top!.id} ${_globalRect(top!)} would take the click');
    // The popup's own content is still there for assistive technology.
    expect(find.semantics.byLabel('15'), findsWidgets);
    semantics.dispose();
  });
}
