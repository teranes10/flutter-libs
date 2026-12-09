import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

class _NoForm extends TFormBase {}

/// Screen readers, keyboards and Flutter web's accessibility mode tap a button through its semantics, without pointer events: the confirm
/// popover of a row action must open that way too.
void main() {
  testWidgets('a semantics tap on a row\'s Archive opens its confirm popover, and the confirm archives', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final archived = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TCrudTable<String, String, _NoForm>(
          items: const ['alpha'],
          archivedItems: const [],
          itemKey: (s) => s,
          itemTitle: (s) => s,
          headers: [TTableHeader.map('Name', (s) => s)],
          onArchive: (s) async {
            archived.add(s);
            return true;
          },
          config: const TCrudConfig<String, String>(pageTitle: 'Things', animateChanges: false),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final archive = find.semantics.byPredicate((n) => n.identifier == 'row-action-archive');
    expect(archive, findsOne);
    // the button's own node (the inner one carries the tap action)
    tester.semantics.tap(find.semantics.descendant(of: archive, matching: find.semantics.byAction(SemanticsAction.tap)).first);
    await tester.pumpAndSettle();
    expect(find.text('Archive "alpha"?'), findsOneWidget);
    // the popover's Archive button (not the row's trigger, nor the Archive tab)
    final confirm = find.semantics.byPredicate(
      (n) =>
          n.getSemanticsData().hasAction(SemanticsAction.tap) &&
          n.getSemanticsData().flagsCollection.isButton &&
          n.getSemanticsData().label == 'Archive',
    );
    expect(confirm, findsOne);
    tester.semantics.tap(confirm);
    await tester.pumpAndSettle();
    expect(archived, ['alpha']);
    handle.dispose();
  });

  testWidgets('a pointer tap on a button trigger opens its popover once; a second tap closes it', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => TPopoverService.confirmArchive(
              context,
              onConfirm: () {},
              name: 'alpha',
              child: TButton(icon: HugeIcons.strokeRoundedArchive, tooltip: 'Archive', onTap: () {}),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Archive "alpha"?'), findsOneWidget); // opened once (the pointer and the button's report are one tap)
    await tester.tap(find.byType(TButton).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Archive "alpha"?'), findsNothing);
  });
}
