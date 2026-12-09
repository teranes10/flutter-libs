import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

class _NoForm extends TFormBase {}

Finder _refresh() => find.byWidgetPredicate((w) => w is TButton && w.tooltip == 'Refresh');

Widget _table({VoidCallback? onRefresh}) => MaterialApp(
      home: Scaffold(
        body: TCrudTable<String, String, _NoForm>(
          items: const ['alpha', 'beta'],
          itemKey: (s) => s,
          itemTitle: (s) => s,
          headers: [TTableHeader.map('Name', (s) => s)],
          onRefresh: onRefresh,
          config: const TCrudConfig<String, String>(pageTitle: 'Things', animateChanges: false),
        ),
      ),
    );

void main() {
  // A client-side list has the top bar's Refresh button (beside the search) only when the caller can reload it: onRefresh.
  testWidgets('a client-side crud table shows Refresh only with onRefresh, and calls it', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_table());
    await tester.pumpAndSettle();
    expect(_refresh(), findsNothing);

    var refreshed = 0;
    await tester.pumpWidget(_table(onRefresh: () => refreshed++));
    await tester.pumpAndSettle();
    expect(_refresh(), findsOneWidget);
    await tester.tap(_refresh());
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  });
}
