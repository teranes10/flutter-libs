import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:te_widgets/te_widgets.dart';

class _NoForm extends TFormBase {}

class _Thing {
  const _Thing(this.id, this.name);
  final String id;
  final String name;
}

final _colors = ThemeData.light().colorScheme;

final _all = [for (var i = 0; i < 40; i++) _Thing('$i', 'thing $i')];

Widget _app(Widget table, {int? themeItemsPerPage}) => MaterialApp(
      theme: ThemeData(extensions: [
        TWidgetThemeExtension.defaultTheme(_colors).copyWith(
          tableTheme: TTableTheme.defaultTheme(_colors).copyWith(itemsPerPage: themeItemsPerPage),
        ),
      ]),
      home: Scaffold(body: table),
    );

TCrudTable<_Thing, String, _NoForm> _table(List<int> sizes, {int itemsPerPage = 0}) => TCrudTable<_Thing, String, _NoForm>(
      itemKey: (t) => t.id,
      itemTitle: (t) => t.name,
      headers: [TTableHeader.map('Name', (t) => t.name)],
      onLoad: (o) async {
        sizes.add(o.itemsPerPage);
        final page = _all.skip(o.offset).take(o.limit).toList();
        return TLoadResult(page, _all.length);
      },
      config: TCrudConfig<_Thing, String>(pageTitle: 'Things', animateChanges: false, storageKey: 'things', itemsPerPage: itemsPerPage),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pump(WidgetTester tester, Widget app) async {
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  testWidgets('TTableTheme.itemsPerPage is the default page size when the config leaves it unset', (tester) async {
    final sizes = <int>[];
    await pump(tester, _app(_table(sizes), themeItemsPerPage: 5));
    expect(sizes, [5]);
  });

  testWidgets('an explicit config itemsPerPage wins over the theme', (tester) async {
    final sizes = <int>[];
    await pump(tester, _app(_table(sizes, itemsPerPage: 25), themeItemsPerPage: 5));
    expect(sizes, [25]);
  });

  testWidgets('a page size the user picks is saved per table and restored over the theme and config', (tester) async {
    final sizes = <int>[];
    await pump(tester, _app(_table(sizes, itemsPerPage: 25), themeItemsPerPage: 5));
    final dataTable = tester.widget<TDataTable<_Thing, String>>(find.byType(TDataTable<_Thing, String>));
    dataTable.controller!.handleItemsPerPageChange(15);
    dataTable.onItemsPerPageChanged!(15);
    await tester.pumpAndSettle();
    expect((await SharedPreferences.getInstance()).getInt('tc_cfg_things_itemsPerPage'), 15);

    // A fresh app session: only the stored value remains.
    await tester.pumpWidget(const SizedBox());
    SharedPreferences.setMockInitialValues({'tc_cfg_things_itemsPerPage': 15});
    sizes.clear();
    await pump(tester, _app(_table(sizes, itemsPerPage: 25), themeItemsPerPage: 5));
    expect(sizes.last, 15);
  });
}
