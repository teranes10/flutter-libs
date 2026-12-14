import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

void main() {
  Future<void> openModal(WidgetTester tester, {bool draggable = true}) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => TModalService.show<void>(context, (_) => const SizedBox(height: 120, child: Text('body')),
              title: 'Drag me', showCloseButton: true, draggable: draggable),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a modal moves by its header and stays on screen; the close button still closes it', (tester) async {
    await openModal(tester);
    final start = tester.getTopLeft(find.text('body'));

    await tester.drag(find.text('Drag me'), const Offset(-120, 60));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('body')) - start, within(distance: 25, from: const Offset(-120, 60)));

    // Far past the bottom-right corner: the card stops at the screen edge.
    await tester.drag(find.text('Drag me'), const Offset(4000, 4000));
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byType(TDragMove));
    expect(card.right, lessThanOrEqualTo(1400.5));
    expect(card.bottom, lessThanOrEqualTo(900.5));

    await tester.tap(find.byType(TIcon).last);
    await tester.pumpAndSettle();
    expect(find.text('body'), findsNothing);
  });

  testWidgets('a modal with draggable: false does not move', (tester) async {
    await openModal(tester, draggable: false);
    final start = tester.getTopLeft(find.text('body'));
    await tester.drag(find.text('Drag me'), const Offset(-120, 60));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('body')), start);
  });

  testWidgets('a popover moves by its header', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: TPopover(title: 'Pop', content: const Text('inside'), child: const Text('trigger')),
        ),
      ),
    ));
    await tester.tap(find.text('trigger'));
    await tester.pumpAndSettle();
    final start = tester.getTopLeft(find.text('inside'));
    await tester.drag(find.text('Pop'), const Offset(80, 40));
    await tester.pumpAndSettle();
    expect(find.text('inside'), findsOneWidget);
    expect(tester.getTopLeft(find.text('inside')) - start, within(distance: 25, from: const Offset(80, 40)));
  });
}
