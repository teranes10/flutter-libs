import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

class _NameForm extends TFormBase {
  final name = TFieldProp<String>('');
  @override
  List<TFormField> get fields => [TFormField.text(name, 'Name')];
}

void main() {
  // The create panel is titled like the add button that opened it, not a generic "Create".
  testWidgets('the create panel takes the add button\'s text as its title', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TCrudTable<String, String, _NameForm>(
          items: const ['alpha'],
          itemKey: (s) => s,
          itemTitle: (s) => s,
          headers: [TTableHeader.map('Name', (s) => s)],
          createForm: _NameForm.new,
          onCreate: (f) async => f.name.value,
          config: const TCrudConfig<String, String>(pageTitle: 'Things', addButtonText: 'New thing', animateChanges: false),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('crud_table_add_button')));
    await tester.pumpAndSettle();
    expect(find.text('New thing'), findsNWidgets(2)); // the button and the panel's title
    expect(find.text('Create'), findsNothing);
  });
}
