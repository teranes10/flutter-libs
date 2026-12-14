import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:te_widgets/te_widgets.dart';

class LayoutBottomBar extends ConsumerWidget {
  const LayoutBottomBar({
    super.key,
    required this.items,
    required this.onOpenMore,
    this.logo,
    this.profile,
    this.showThemeToggle = true,
    this.showColorToggle = true,
    this.showLogout = true,
    this.onLogout,
  });

  final List<TSidebarItem> items;
  final Widget? logo;
  final VoidCallback onOpenMore;

  /// When set, a profile item sits just before "More"; tapping it opens the profile menu
  /// (name and role header, then theme, customize and log out).
  final Widget? profile;
  final bool showThemeToggle;
  final bool showColorToggle;
  final bool showLogout;
  final VoidCallback? onLogout;

  static const moreIcon = HugeIcons.strokeRoundedMenu11;

  /// The profile item's avatar, sized to sit in an icon slot.
  static Widget profileAvatar(Widget profile, {double size = 24}) => LayoutProfileButton.avatarOf(profile, size: size, padding: 0);

  List<TDropdownItem>? _profileMenu(BuildContext context, WidgetRef ref) => profile == null
      ? null
      : LayoutProfileButton.menuItems(
          context,
          ref,
          profile: profile!,
          showThemeToggle: showThemeToggle,
          showColorToggle: showColorToggle,
          showLogout: showLogout,
          onLogout: onLogout,
        );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentRoute = GoRouterState.of(context).uri.toString();
    final profileMenu = _profileMenu(context, ref);
    if (items.length == 1) return _buildSingleItemBar(context, currentRoute, profileMenu);

    var currentIndex = -1;
    for (var i = 0; i < items.length; i++) {
      if (items[i].containsRoute(currentRoute)) {
        currentIndex = i;
        break;
      }
    }

    return TBottomBar(
      floating: true,
      currentIndex: currentIndex,
      onTap: (index) {
        if (index < items.length) {
          items[index].tap(context);
        } else if (profileMenu == null || index > items.length) {
          onOpenMore();
        } // else: the profile item, whose dropdown opens itself
      },
      items: [
        for (final item in items) TBottomBarItem(icon: item.icon ?? HugeIcons.strokeRoundedCircle, label: item.text ?? ''),
        if (profileMenu != null) TBottomBarItem(icon: profileAvatar(profile!), label: 'Profile', items: profileMenu),
        const TBottomBarItem(icon: moreIcon, label: 'More'),
      ],
    );
  }

  /// One qualified item: logo on the left, item in the center, "More" on the right.
  Widget _buildSingleItemBar(BuildContext context, String currentRoute, List<TDropdownItem>? profileMenu) {
    final colors = context.colors;
    final item = items.first;
    final isActive = item.containsRoute(currentRoute);
    final contentColor = isActive ? colors.primary : colors.onSurfaceVariant;

    return TBottomBar.floatingShell(
      context,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  if (logo != null)
                    SizedBox(
                      height: 32,
                      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: logo),
                    ),
                ],
              ),
            ),
            InkWell(
              onTap: () => item.tap(context),
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TIcon.raw(item.icon ?? HugeIcons.strokeRoundedCircle, color: contentColor, size: 24),
                    const SizedBox(height: 4),
                    Text(item.text ?? '',
                        style: TextStyle(color: contentColor, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (profileMenu != null)
                    TDropdown(
                      triggerMode: TDropdownTriggerMode.tap,
                      items: profileMenu,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: profileAvatar(profile!),
                      ),
                    ),
                  InkWell(
                    onTap: onOpenMore,
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: TIcon.raw(moreIcon, color: colors.onSurfaceVariant, size: 24),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
