import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:te_widgets/te_widgets.dart';

class _Form extends TFormBase {
  _Form({this.enabled = true});

  final bool enabled;
  final name = TFieldProp<String>('');

  @override
  bool get persistDraft => enabled;
  @override
  String? get draftKey => 'test';
  @override
  Map<String, dynamic> toDraft() => {'name': name.value};
  @override
  void restoreDraft(Map<String, dynamic> draft) => name.value = draft['name'] as String;

  @override
  List<TFormField> get fields => [TFormField.text(name, 'Name')];
}

void main() {
  const key = 'te_form_draft:test';

  Future<_Form> open(WidgetTester tester, {bool enabled = true}) async {
    final form = _Form(enabled: enabled);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(onPressed: () => TFormService.show(context, form), child: const Text('open')),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return form;
  }

  Future<String?> stored() async => (await SharedPreferences.getInstance()).getString(key);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('off: nothing is stored', (tester) async {
    final form = await open(tester, enabled: false);
    form.name.value = 'Acme';
    await tester.pump(const Duration(seconds: 1));
    expect(await stored(), isNull);
  });

  testWidgets('an untouched form stores nothing', (tester) async {
    await open(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(await stored(), isNull);
  });

  testWidgets('a change is stored while open and restored by a new form', (tester) async {
    final form = await open(tester);
    form.name.value = 'Acme';
    await tester.pump(const Duration(seconds: 1));
    expect(await stored(), '0|{"name":"Acme"}');

    // the app goes away without Save or Cancel, as on a refresh
    await tester.pumpWidget(const SizedBox());
    final again = await open(tester);
    expect(again.name.value, 'Acme');
    expect(find.text('Acme'), findsOneWidget);
  });

  testWidgets('Cancel clears the draft', (tester) async {
    final form = await open(tester);
    form.name.value = 'Acme';
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await stored(), isNull);
  });

  testWidgets('Save clears the draft', (tester) async {
    final form = await open(tester);
    form.name.value = 'Acme';
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await stored(), isNull);
  });

  testWidgets('a draft that cannot be read is dropped', (tester) async {
    SharedPreferences.setMockInitialValues({key: 'nonsense'});
    final form = await open(tester);
    expect(form.name.value, '');
    expect(await stored(), isNull);
  });
}
