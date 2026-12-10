import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:te_widgets/te_widgets.dart';

/// The page of a `TSidebarItem(tabs: true)`: its tabs down the left (across the top when narrow), the open tab's page beside them. Each tab is a
/// route, so a tab can be linked to and the back button moves between them. `toGoRoutes()` builds it; use it directly only with routes of your
/// own.
class TSidebarTabsPage extends StatelessWidget {
  const TSidebarTabsPage(
      {super.key,
      required this.item,
      required this.location,
      required this.child,
      this.tabsWidth = 220,
      this.breakpoint = 760,
      this.contentGap = 20});

  final TSidebarItem item;

  /// The current path, to mark the open tab.
  final String location;
  final Widget child;
  final double tabsWidth;

  /// Below this width the tabs run across the top instead.
  final double breakpoint;

  /// Space between the tabs' divider and the page.
  final double contentGap;

  @override
  Widget build(BuildContext context) {
    final tabs = item.tabItemsIn(context);
    final selected = tabs.where((t) => t.containsRoute(location)).firstOrNull?.route;
    TTabs<String> bar(Axis axis) => TTabs<String>(
          key: const ValueKey('sidebar-tabs'),
          axis: axis,
          scrollable: axis == Axis.horizontal,
          flowOnMobile: false,
          iconBesideText: axis == Axis.vertical,
          indicatorAtStart: axis == Axis.vertical,
          indicatorWidth: axis == Axis.vertical ? 2 : 1,
          tabPadding: axis == Axis.vertical ? const EdgeInsets.symmetric(vertical: 9, horizontal: 12) : null,
          selectedValue: selected,
          onTabChanged: (route) {
            if (route != selected) context.go(route);
          },
          tabs: [for (final t in tabs) TTab<String>(value: t.route!, text: t.text, icon: t.icon)],
        );

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [bar(Axis.horizontal), Expanded(child: child)],
          );
        }
        final colors = context.colors;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: tabsWidth,
              decoration: BoxDecoration(border: Border(right: BorderSide(color: colors.outlineVariant.withAlpha(160)))),
              child: SingleChildScrollView(
                // the layout already pads the page: the tabs start at its edge
                padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    if (item.text != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(item.text!, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      ),
                    bar(Axis.vertical),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(padding: EdgeInsets.only(left: contentGap), child: child),
            ),
          ],
        );
      },
    );
  }
}
