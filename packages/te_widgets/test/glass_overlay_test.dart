import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

ThemeData _theme(bool dark, bool glass) {
  final base = dark ? TAppTheme.defaultTheme().darkTheme : TAppTheme.defaultTheme().lightTheme;
  if (!glass) return base;
  return base.copyWith(extensions: [base.extension<TWidgetThemeExtension>()!.copyWith(glass: const TGlassStyle())]);
}

Widget _app(Widget home, {bool dark = false, bool glass = true}) =>
    ProviderScope(child: MaterialApp(theme: _theme(dark, glass), home: Scaffold(body: Center(child: home))));

/// Overlays that float over arbitrary content (menus and dropdowns, side sheets) use the same backed glass as panes over a web map: a dense
/// fill in the overlay tint with the layout's own background painted inside, so they read on every screen.
void main() {
  Finder backed(Finder within) => find.descendant(of: within, matching: find.byType(TGlassBackdrop));

  testWidgets('a dropdown\'s panel is a backed overlay in glass mode, and plain without glass', (tester) async {
    for (final glass in [true, false]) {
      await tester.pumpWidget(_app(
        TDropdown(
          triggerMode: TDropdownTriggerMode.tap,
          items: [TDropdownItem(text: 'Profile', onTap: () {}), TDropdownItem(text: 'Sign out', onTap: () {})],
          child: const Text('Menu'),
        ),
        glass: glass,
      ));
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      final panel = find.byWidgetPredicate((w) => w.runtimeType.toString().startsWith('TMenuOverlayPanel'));
      expect(panel, findsOneWidget);
      if (glass) {
        expect(backed(panel), findsOneWidget);
        expect(find.descendant(of: backed(panel), matching: find.byType(TGlassBackground)), findsOneWidget);
        final surface = tester.widget<TGlassSurface>(find.ancestor(of: backed(panel), matching: find.byType(TGlassSurface)).first);
        expect(surface.alpha, TGlassTuning.overlayFillAlpha);
      } else {
        expect(backed(panel), findsNothing);
      }
      expect(find.text('Sign out'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(5, 5)); // close
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a side sheet (e.g. the theme customizer) is a backed overlay, tinted with the theme background in dark mode',
      (tester) async {
    await tester.pumpWidget(_app(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => TSheetService.showSideSheet<void>(context, (_) => const Text('Panel body'), title: 'Customize theme'),
          child: const Text('Open'),
        ),
      ),
      dark: true,
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Panel body'), findsOneWidget);
    final surface = tester.widget<TGlassSurface>(find.ancestor(of: find.text('Panel body'), matching: find.byType(TGlassSurface)).first);
    expect(surface.alpha, TGlassTuning.overlayFillAlpha);
    final ctx = tester.element(find.text('Panel body'));
    expect(surface.color, Theme.of(ctx).scaffoldBackgroundColor);
    expect(find.ancestor(of: find.text('Panel body'), matching: find.byType(TGlassBackdrop)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
