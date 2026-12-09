import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

class _NoForm extends TFormBase {}

void main() {
  // One search field serves both tabs: it shows the search of the tab on show, so the archive is not "searched" by text it does not apply.
  testWidgets('the search field holds each tab\'s own search', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TCrudTable<String, String, _NoForm>(
          items: const ['alpha', 'beta'],
          archivedItems: const ['gamma'],
          itemKey: (s) => s,
          itemTitle: (s) => s,
          headers: [TTableHeader.map('Name', (s) => s)],
          onArchive: (s) async => true,
          onRestore: (s) async => true,
          config: const TCrudConfig<String, String>(pageTitle: 'Things', animateChanges: false),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final search = find.descendant(of: find.byKey(const ValueKey('crud_table_search_field')), matching: find.byType(EditableText));
    await tester.enterText(search, 'alp');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('beta'), findsNothing);

    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(search).controller.text, isEmpty);
    expect(find.text('gamma'), findsWidgets);

    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(search).controller.text, 'alp');
  });
}
