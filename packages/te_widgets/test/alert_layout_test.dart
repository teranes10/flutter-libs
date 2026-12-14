import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

void main() {
  Future<void> open(WidgetTester tester, void Function(BuildContext) show) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => TextButton(onPressed: () => show(context), child: const Text('open'))),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('an alert lays out content holding a LayoutBuilder (it is not measured for intrinsic size)', (tester) async {
    await open(
        tester,
        (context) => TAlertService.confirm(context,
            title: 'Send?',
            text: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              LayoutBuilder(builder: (context, c) => Text('summary ${c.maxWidth > 0}')),
              const Text('details'),
            ])));
    expect(tester.takeException(), isNull);
    expect(find.text('summary true'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
  });

  testWidgets('prompt and progress alerts still lay out', (tester) async {
    await open(tester, (context) => TAlertService.prompt(context, title: 'Name', onConfirm: (_) {}));
    expect(tester.takeException(), isNull);
    expect(find.text('Submit'), findsOneWidget);
  });
}
