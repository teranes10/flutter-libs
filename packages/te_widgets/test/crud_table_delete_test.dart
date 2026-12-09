import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

class _NoForm extends TFormBase {}

Finder _action(String id) => find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == 'row-action-$id');

void main() {
  // Without an archive, deleting removes an active row: Delete is one of the row's actions (and the detail header's), confirmed by a popover;
  // a row canDelete refuses has none.
  testWidgets('a crud table without an archive deletes from the row actions', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deleted = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TCrudTable<String, String, _NoForm>(
          items: const ['alpha', 'beta', 'kept'],
          itemKey: (s) => s,
          itemTitle: (s) => s,
          headers: [TTableHeader.map('Name', (s) => s)],
          onDelete: (s) async {
            deleted.add(s);
            return true;
          },
          config: TCrudConfig<String, String>(pageTitle: 'Things', canDelete: (s) async => s != 'kept', animateChanges: false),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(_action('delete'), findsNWidgets(2)); // not on "kept"
    await tester.tap(_action('delete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last); // the confirm popover
    await tester.pumpAndSettle();
    expect(deleted, ['alpha']);
    expect(find.text('alpha'), findsNothing);
    expect(find.text('beta'), findsWidgets);
  });
}
