import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

enum _Fruit { apple, pear }

void main() {
  testWidgets('a value set from outside selects its item when the values are not the keys (an enum keyed by name)', (t) async {
    final value = ValueNotifier<List<_Fruit>?>([]);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TMultiSelect<_Fruit, _Fruit, String>(
            label: 'Fruit',
            items: _Fruit.values,
            itemText: (f) => f.name,
            itemValue: (f) => f,
            itemKey: (f) => f.name,
            valueNotifier: value,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    value.value = [_Fruit.pear];
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('pear'), findsWidgets);
  });
}
