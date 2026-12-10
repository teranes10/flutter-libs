import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// Title row at the top of a content page: optional [icon], [title], [subtitle] and trailing [actions], laid out like
/// the [TCrudTable] page header (a [TTile.h3]). Sitting on the light wash's deep top band it switches to light text and
/// light outline buttons by itself ([TOnWash]); elsewhere it uses the regular colours.
///
/// ```dart
/// TPageHeader(
///   title: 'Products',
///   subtitle: 'Manage your product catalog',
///   icon: HugeIcons.strokeRoundedPackage,
///   actions: [TButton(text: 'Add', onPressed: (_) {})],
/// )
/// ```
class TPageHeader extends StatelessWidget {
  /// Page title.
  final String title;

  /// Line under the title.
  final String? subtitle;

  /// Leading icon (any icon [TTile] accepts).
  final dynamic icon;

  /// Widgets at the right end of the row (buttons, menus).
  final List<Widget> actions;

  /// Space around the header. Defaults to 24 below it.
  final EdgeInsetsGeometry padding;

  const TPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.actions = const [],
    this.padding = const EdgeInsets.only(bottom: 24),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: TOnWash(
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: TTile.h3(icon: icon, iconBackgroundColor: Colors.transparent, title: title, subtitle: subtitle),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
