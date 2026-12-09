import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

void main() {
  // On the web (semantics on) mounting the list's overlay can drop the field's text input, which the browser reports as a blur: the search
  // field then could not be typed into. A blur while the list is opening is ignored and the field keeps its focus; a later one is the user leaving.
  testWidgets('a searchable select keeps its focus through a blur while its list opens', (t) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TSelect<String, String, String>(
            label: 'Address',
            focusNode: focus,
            items: const ['Queen St', 'Adelaide St'],
            itemText: (s) => s,
            itemKey: (s) => s,
          ),
        ),
      ),
    );
    await t.tap(find.byType(TextField));
    await t.pump();
    expect(focus.hasFocus, isTrue);

    focus.unfocus(); // the blur of the overlay mounting
    await t.pump();
    await t.pump();
    expect(focus.hasFocus, isTrue);
    await t.enterText(find.byType(TextField), 'Que');
    await t.pump(const Duration(milliseconds: 600));

    focus.unfocus(); // later: the user left
    await t.pump();
    await t.pump();
    expect(focus.hasFocus, isFalse);
    await t.pumpAndSettle();
  });
}
