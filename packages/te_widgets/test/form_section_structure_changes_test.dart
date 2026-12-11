import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

/// A section's own form opens more fields (its "Edit"): only its structureChanges says so.
class _SideForm extends TFormBase {
  final address = TFieldProp<String>('');
  final siteName = TFieldProp<String>('');
  final showDetails = ValueNotifier<bool>(false);

  @override
  Listenable get structureChanges => showDetails;

  @override
  List<TFormField> get fields => [
        TFormField.text(address, 'Address'),
        if (showDetails.value) TFormField.text(siteName, 'Site name'),
      ];
}

class _BookingForm extends TFormBase {
  final customer = TFieldProp<String>('');
  final pickup = _SideForm();

  @override
  TFormType? get defaultFormType => TFormType.horizontalTabs;

  @override
  List<TFormTab> get tabs => [
        TFormTab.fields(title: 'Customer', fields: [TFormField.text(customer, 'Customer')]),
        TFormTab.form(title: 'Pickup', form: pickup),
      ];
}

void main() {
  testWidgets('a section form\'s structureChanges rebuilds its fields', (tester) async {
    final form = _BookingForm();
    await tester.pumpWidget(MaterialApp(
      theme: TAppTheme.defaultTheme().lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(child: TFormBuilder(input: form, initialTabValue: 'Pickup')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Address', findRichText: true), findsWidgets);
    expect(find.text('Site name', findRichText: true), findsNothing);

    form.pickup.showDetails.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Site name', findRichText: true), findsWidgets, reason: 'the section re-reads its form\'s fields');

    form.pickup.showDetails.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Site name', findRichText: true), findsNothing);
  });
}
