import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

class _NoForm extends TFormBase {}

class _Thing {
  const _Thing(this.id, this.name);
  final String id;
  final String name;
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = const Size(1300, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _app(Widget table) => MaterialApp(home: Scaffold(body: table));

TCrudConfig<_Thing, String> _config({List<TButtonGroupItem> Function(_Thing)? rowActions}) =>
    TCrudConfig<_Thing, String>(pageTitle: 'Things', animateChanges: false, rowActions: rowActions);

/// What a page needs from TCrudTable for live and server-paged lists, without bringing its own list controller.
void main() {
  testWidgets('items: null is "still loading" (chrome and skeleton rows); the first list fills in, a new one replaces it in place', (
    tester,
  ) async {
    _size(tester);
    List<_Thing>? items;
    late StateSetter setOuter;
    await tester.pumpWidget(_app(StatefulBuilder(builder: (context, setState) {
      setOuter = setState;
      return TCrudTable<_Thing, String, _NoForm>(
        items: items,
        itemKey: (t) => t.id,
        itemTitle: (t) => t.name,
        headers: [TTableHeader.map('Name', (t) => t.name)],
        config: _config(),
      );
    })));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Things'), findsOneWidget);
    expect(find.byKey(const ValueKey('list_skeleton')), findsOneWidget);

    setOuter(() => items = const [_Thing('1', 'alpha'), _Thing('2', 'beta')]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('list_skeleton')), findsNothing);
    expect(find.text('alpha'), findsWidgets);

    setOuter(() => items = const [_Thing('1', 'alpha'), _Thing('3', 'gamma')]);
    await tester.pumpAndSettle();
    expect(find.text('gamma'), findsWidgets);
    expect(find.text('beta'), findsNothing);
  });

  testWidgets('a client-side search matches itemToString, not the item\'s toString', (tester) async {
    _size(tester);
    await tester.pumpWidget(_app(TCrudTable<_Thing, String, _NoForm>(
      items: const [_Thing('1', 'alpha'), _Thing('2', 'beta')],
      itemKey: (t) => t.id,
      itemToString: (t) => t.name,
      searchDelay: 50,
      itemTitle: (t) => t.name,
      headers: [TTableHeader.map('Name', (t) => t.name)],
      config: _config(),
    )));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'bet');
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(find.text('beta'), findsWidgets);
    expect(find.text('alpha'), findsNothing);
  });

  testWidgets('server side: searchDelay sets the debounce, and a new refreshKey re-reads the first page', (tester) async {
    _size(tester);
    final searches = <String?>[];
    Object refresh = 1;
    late StateSetter setOuter;
    await tester.pumpWidget(_app(StatefulBuilder(builder: (context, setState) {
      setOuter = setState;
      return TCrudTable<_Thing, String, _NoForm>(
        onLoad: (o) async {
          searches.add(o.search);
          return const TLoadResult([_Thing('1', 'alpha')], 1);
        },
        refreshKey: refresh,
        searchDelay: 300,
        itemKey: (t) => t.id,
        itemTitle: (t) => t.name,
        headers: [TTableHeader.map('Name', (t) => t.name)],
        config: _config(),
      );
    })));
    await tester.pumpAndSettle();
    final first = searches.length;
    expect(first, greaterThan(0));

    await tester.enterText(find.byType(EditableText).first, 'al');
    await tester.pump(const Duration(milliseconds: 350)); // well before the 2500 ms default
    await tester.pumpAndSettle();
    expect(searches.last, 'al');

    final beforeRefresh = searches.length;
    setOuter(() => refresh = 2);
    await tester.pumpAndSettle();
    expect(searches.length, greaterThan(beforeRefresh));
  });

  testWidgets('a move is reported as keys: the moved row and the row it now sits next to', (tester) async {
    _size(tester);
    final moves = <(String, String)>[];
    late TListController<_Thing, String> controller;
    await tester.pumpWidget(_app(TCrudTable<_Thing, String, _NoForm>(
      items: const [_Thing('a', 'A'), _Thing('b', 'B'), _Thing('c', 'C')],
      itemKey: (t) => t.id,
      itemTitle: (t) => t.name,
      onReorder: (moved, anchor) => moves.add((moved, anchor)),
      onControllerReady: (c) => controller = c,
      headers: [TTableHeader.map('Name', (t) => t.name)],
      config: _config(),
    )));
    await tester.pumpAndSettle();
    expect(controller.reorderable, isTrue);

    controller.reorder(0, 2); // A dragged below C: it now sits right after C
    expect(moves.single, ('a', 'c'));
  });

  testWidgets('rowActions sit in the table\'s own Actions column after View, keeping their text and id; no second column', (tester) async {
    final semantics = tester.ensureSemantics();
    _size(tester);
    var opened = '';
    await tester.pumpWidget(_app(TCrudTable<_Thing, String, _NoForm>(
      items: const [_Thing('1', 'alpha'), _Thing('2', 'beta')],
      itemKey: (t) => t.id,
      itemTitle: (t) => t.name,
      expandedBuilder: (context, item, index) => Text('detail ${item.data.name}'),
      headers: [TTableHeader.map('Name', (t) => t.name)],
      config: _config(
        rowActions: (t) => [
          if (t.id == '1')
            TButtonGroupItem(
              text: 'Find drivers',
              semanticIdentifier: 'thing-find',
              showFlat: true,
              onPressed: (_) => opened = t.name,
            ),
        ],
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Actions'), findsOneWidget);
    expect(find.text('Details'), findsNothing);
    expect(find.text('Find drivers'), findsOneWidget); // only the row that asks for it
    expect(find.bySemanticsIdentifier('row-action-view'), findsNWidgets(2));
    expect(find.bySemanticsIdentifier('thing-find'), findsOneWidget);

    await tester.tap(find.text('Find drivers'));
    await tester.pumpAndSettle();
    expect(opened, 'alpha');
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
