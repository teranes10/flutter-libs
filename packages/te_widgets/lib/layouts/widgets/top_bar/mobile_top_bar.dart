import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

class LayoutMobileTopBar extends StatelessWidget {
  const LayoutMobileTopBar({
    super.key,
    required this.resolvedItems,
    required this.showHamburgerMenu,
    required this.isSidebarOpen,
    required this.onToggleSidebar,
    this.actions,
    this.showFullscreenToggle = false,
  });

  final List<TSidebarItem> resolvedItems;
  final bool showHamburgerMenu;
  final bool isSidebarOpen;
  final VoidCallback onToggleSidebar;

  /// Shown at the right, before the menu button.
  final List<Widget>? actions;
  final bool showFullscreenToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                if (Navigator.canPop(context))
                  TButton(
                    type: TButtonType.icon,
                    icon: HugeIcons.strokeRoundedArrowLeft01,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                Expanded(
                  child: LayoutPageHeader(),
                ),
              ],
            ),
          ),
          if ((actions?.isNotEmpty ?? false) || (showFullscreenToggle && TFullscreen.isSupported))
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                ...?actions,
                if (showFullscreenToggle && TFullscreen.isSupported) const LayoutFullscreenToggleButton(),
              ],
            ),
          if (showHamburgerMenu) ...[
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: TButton(
                key: ValueKey(isSidebarOpen),
                type: TButtonType.icon,
                icon: isSidebarOpen ? HugeIcons.strokeRoundedCancel01 : HugeIcons.strokeRoundedMenu01,
                size: TButtonSize.md.copyWith(icon: 20),
                color: colors.onSurface,
                onTap: onToggleSidebar,
                tooltip: isSidebarOpen ? 'Close menu' : 'Open menu',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
