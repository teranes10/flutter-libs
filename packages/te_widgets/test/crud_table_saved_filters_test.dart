import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:te_widgets/te_widgets.dart';

class _NoForm extends TFormBase {}

void main() {
  Future<void> pumpTable(WidgetTester tester, {required String key, required double width, required Map<String, dynamic> saved}) async {
    // Each test its own key: the SharedPreferences instance is cached across tests.
    SharedPreferences.setMockInitialValues({'tc_cfg_${key}_filters_active': jsonEncode(saved)});
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TCrudTable<String, String, _NoForm>(
          items: const ['alpha', 'beta', 'gamma'],
          itemKey: (s) => s,
          itemTitle: (s) => s,
          headers: [TTableHeader.map('Name', (s) => s)],
          config: TCrudConfig<String, String>(
            pageTitle: 'Things',
            storageKey: key,
            animateChanges: false,
            filters: [
              TFilterDef<String>(key: 'name', label: 'Name', type: TFilterType.text, operators: TFilterOperator.all, map: (s) => s),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle(const Duration(seconds: 1));
  }

  Rect searchRect(WidgetTester tester) => tester.getRect(find.byKey(const ValueKey('crud_table_search_field')));

  testWidgets('saved filters show as chips before the search; tap turns one off and on, × removes it', (tester) async {
    await pumpTable(tester, key: 'things', width: 1400, saved: {
      'name': {'eq': 'alpha'},
    });

    // Column, operator icon, value.
    Finder chipOf(String value) => find.ancestor(of: find.text(value), matching: find.byType(TChip));
    final chip = chipOf('alpha');
    expect(chip, findsOneWidget);
    expect(find.descendant(of: chip, matching: find.text('Name')), findsOneWidget);
    expect(tester.widget<TTooltip>(find.ancestor(of: chip, matching: find.byType(TTooltip)).first).message,
        'Name = alpha\nApplied: tap to turn off');
    expect(find.text('beta'), findsNothing);
    // On the search's line, just before it, bottom-aligned in that line.
    final chipRect = tester.getRect(chip);
    expect(chipRect.bottom, moreOrLessEquals(searchRect(tester).bottom, epsilon: 1));
    expect(chipRect.right, lessThan(searchRect(tester).left));

    await tester.tap(chip);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('beta'), findsWidgets, reason: 'turned off: the list is no longer filtered');
    expect(chipOf('alpha'), findsOneWidget, reason: 'the turned-off filter stays saved');

    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('tc_cfg_things_filters_active_disabled'), isNotNull);

    await tester.tap(chipOf('alpha'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('beta'), findsNothing, reason: 'turned on again');

    await tester.tap(find.descendant(of: find.byType(TChip), matching: find.byType(TIcon)).last);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(chipOf('alpha'), findsNothing);
    expect(find.text('beta'), findsWidgets);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('tc_cfg_things_filters_active'), isNull);
  });

  testWidgets('chips that do not fit beside the search get their own line, from the left', (tester) async {
    await pumpTable(tester, key: 'long', width: 1000, saved: {
      'name': {
        'contains': 'a rather long piece of text',
        'startsWith': 'another long piece of text',
        'endsWith': 'and yet another piece',
      },
    });

    final first = tester.getRect(find.ancestor(of: find.text('a rather long piece of text'), matching: find.byType(TChip)));
    final search = searchRect(tester);
    expect(first.top, greaterThan(search.bottom));
    expect(first.left, lessThan(100));
  });
}
