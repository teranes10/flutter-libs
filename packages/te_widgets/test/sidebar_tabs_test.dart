import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:te_widgets/te_widgets.dart';

final _items = [
  const TSidebarItem(icon: HugeIcons.strokeRoundedDashboardSquare01, text: 'Dashboard', route: 'dashboard', page: Text('Dashboard page')),
  const TSidebarItem(
    icon: HugeIcons.strokeRoundedSettings01,
    text: 'Settings',
    route: 'settings',
    tabs: true,
    children: [
      TSidebarItem(icon: HugeIcons.strokeRoundedUserMultiple, text: 'Users', route: 'users', page: Text('Users page')),
      TSidebarItem(icon: HugeIcons.strokeRoundedInvoice03, text: 'Pricing', route: 'pricing', page: Text('Pricing page')),
    ],
  ),
];

Widget _app(String start, {bool showBreadcrumbs = true}) {
  final router = GoRouter(
    initialLocation: start,
    routes: [
      ShellRoute(
        builder: (context, state, child) => TLayout(items: _items, showBreadcrumbs: showBreadcrumbs, child: child),
        routes: _items.toGoRoutes(),
      ),
    ],
  );
  return ProviderScope(child: MaterialApp.router(theme: TAppTheme.defaultTheme().lightTheme, routerConfig: router));
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  test('a tabs item gives a redirect for its own path and a shell around its tab routes, which keep their addresses', () {
    final routes = _items.toGoRoutes();
    expect(routes.whereType<GoRoute>().map((r) => r.path), containsAll(['/dashboard', '/settings']));
    final shell = routes.whereType<ShellRoute>().single;
    expect(shell.routes.cast<GoRoute>().map((r) => r.path), ['/settings/users', '/settings/pricing']);
  });

  testWidgets('Settings is one menu entry; opening it shows the first tab, the tabs switch the page and the address', (tester) async {
    _size(tester);
    await tester.pumpWidget(_app('/dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('Users'), findsNothing); // no submenu in the sidebar

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sidebar-tabs')), findsOneWidget);
    expect(find.text('Users page'), findsOneWidget);

    await tester.tap(find.text('Pricing'));
    await tester.pumpAndSettle();
    expect(find.text('Pricing page'), findsOneWidget);
    final router = GoRouter.of(tester.element(find.text('Pricing page')));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/settings/pricing');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tab opened by its address shows the tabs with it selected; Settings stays the active menu entry', (tester) async {
    _size(tester);
    await tester.pumpWidget(_app('/settings/pricing'));
    await tester.pumpAndSettle();
    expect(find.text('Pricing page'), findsOneWidget);
    final settings = TSidebarItemsResolver.resolve(_items)[1];
    expect(settings.isRouteActive('/settings/pricing'), isTrue);
    expect(settings.visibleChildren, isEmpty);
  });

  testWidgets('showBreadcrumbs: false leaves the route trail out of the top bar', (tester) async {
    _size(tester);
    await tester.pumpWidget(_app('/dashboard'));
    await tester.pumpAndSettle();
    expect(find.byType(TBreadcrumbs), findsOneWidget);

    await tester.pumpWidget(_app('/dashboard', showBreadcrumbs: false));
    await tester.pumpAndSettle();
    expect(find.byType(TBreadcrumbs), findsNothing);
  });
}
