import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// The position and visibility of the text labels in [TBottomBar].
enum TBottomBarTextPosition {
  /// Label on the right of icon, only when active.
  rightActive,

  /// Label below icon, always shown.
  bottomAlways,

  /// Label below icon, only when active.
  bottomActive,

  /// No label shown.
  none,
}

/// A highly customizable bottom navigation bar.
///
/// `TBottomBar` supports different text positions and visual variants
/// for the active item highlight.
///
/// ## Usage
///
/// ```dart
/// TBottomBar(
///   currentIndex: _index,
///   onTap: (index) => setState(() => _index = index),
///   items: [
///     TBottomBarItem(icon: HugeIcons.strokeRoundedHome01, label: 'Home'),
///     TBottomBarItem(icon: HugeIcons.strokeRoundedSearch01, label: 'Search'),
///     TBottomBarItem(icon: HugeIcons.strokeRoundedUser, label: 'Profile'),
///   ],
///   variant: TVariant.tonal,
///   textPosition: TBottomBarTextPosition.rightActive,
/// )
/// ```
class TBottomBar extends StatelessWidget {
  /// The list of items to display in the bottom bar.
  final List<TBottomBarItem> items;

  /// The index of the currently active item.
  final int currentIndex;

  /// Callback fired when an item is tapped.
  final ValueChanged<int>? onTap;

  /// The visual variant for the active item's highlight.
  final TVariant variant;

  /// The position and visibility of the labels.
  final TBottomBarTextPosition textPosition;

  /// The primary color used for the active item highlight.
  /// Defaults to the theme's primary color.
  final Color? color;

  /// The background color of the bottom bar.
  final Color? background;

  /// The padding around the bottom bar content.
  final EdgeInsets? padding;

  /// The margin around the bottom bar.
  final EdgeInsets? margin;

  /// The border radius of the active item highlight.
  final double? borderRadius;

  /// The height of the bottom bar.
  final double? height;

  final TextStyle? textStyle;
  final double iconSize;
  final EdgeInsets itemPadding;

  /// Plays a light selection haptic when an item is tapped. Defaults to true.
  final bool haptic;

  /// Draws the bar as a floating pill inset from the screen edges (glass when glass is on, else a raised surface)
  /// instead of a full-width edge-to-edge bar. [margin] then sets the inset; defaults to 12 at the sides and 10 below.
  final bool floating;

  /// Creates a bottom bar.
  const TBottomBar({
    super.key,
    required this.items,
    required this.currentIndex,
    this.onTap,
    this.variant = TVariant.tonal,
    this.textPosition = TBottomBarTextPosition.rightActive,
    this.color,
    this.background,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    this.margin,
    this.borderRadius,
    this.height,
    this.textStyle,
    this.iconSize = 24,
    this.itemPadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.haptic = true,
    this.floating = false,
  });

  /// Default inset of a [floating] bar.
  static const EdgeInsets floatingMargin = EdgeInsets.fromLTRB(12, 0, 12, 10);

  /// Wraps [child] in the floating pill shell shared by [TBottomBar] and layout bars built around custom content:
  /// safe area, [margin] inset, and a glass surface (or a raised surface without glass).
  static Widget floatingShell(BuildContext context, {required Widget child, EdgeInsets? margin, Color? background, double? height}) {
    final colors = context.colors;
    final radius = BorderRadius.circular(32);
    final glass = TGlassStyle.resolve(context);
    final bg = background ?? colors.surface;

    final Widget pill = glass != null
        ? TGlassSurface(style: glass, borderRadius: radius, color: bg, child: SizedBox(height: height, child: child))
        : Container(
            height: height,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: radius,
              border: Border.all(color: colors.outlineVariant.withAlpha(160)),
              boxShadow: [
                BoxShadow(color: colors.shadow.withAlpha(colors.isDarkMode ? 60 : 26), blurRadius: 18, offset: const Offset(0, 6)),
              ],
            ),
            child: ClipRRect(borderRadius: radius, child: child),
          );

    return SafeArea(top: false, child: Padding(padding: margin ?? floatingMargin, child: pill));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mBackground = background ?? colors.surface;
    final mBorderRadius =
        borderRadius ?? (textPosition == TBottomBarTextPosition.rightActive || textPosition == TBottomBarTextPosition.none ? 24 : 14);

    final row = Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        for (int index = 0; index < items.length; index++)
          if (!context.authResolve(items[index].permission, target: TAuthTarget.bottomBar, onDenied: items[index].onDenied).isHidden)
            _buildItem(context, index, mBorderRadius),
      ],
    );

    if (floating) {
      return floatingShell(
        context,
        margin: margin,
        background: background,
        height: height,
        child: Padding(padding: padding ?? const EdgeInsets.all(6), child: row),
      );
    }

    final glass = TGlassStyle.resolve(context) != null;

    final bar = Container(
      margin: margin,
      padding: padding,
      height: height,
      decoration: BoxDecoration(
        // Glass: the blurred translucent bar (below) replaces the opaque fill and shadow.
        color: glass ? null : mBackground,
        boxShadow: glass
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
      ),
      child: SafeArea(top: false, child: row),
    );

    return TGlassBar.wrap(context, color: mBackground, frosted: true, child: bar);
  }

  Widget _buildItem(BuildContext context, int index, double mBorderRadius) {
    final item = items[index];
    final disabled = context.authResolve(item.permission, target: TAuthTarget.bottomBar, onDenied: item.onDenied).isDisabled;
    final isActive = index == currentIndex;

    final hasDropdown = item.items != null && item.items!.isNotEmpty;
    final child = _BottomBarItemWidget(
      item: item,
      isActive: isActive,
      variant: variant,
      textPosition: textPosition,
      color: color,
      borderRadius: mBorderRadius,
      // An item with a dropdown leaves the tap to the TDropdown around it: an active InkWell here would win the
      // gesture arena and the dropdown would never open.
      onTap: hasDropdown
          ? null
          : () {
              if (haptic) TFeedback.selection();
              onTap?.call(index);
            },
      textStyle: textStyle,
      iconSize: iconSize,
      padding: itemPadding,
      raised: !floating,
    );

    if (disabled) return IgnorePointer(child: Opacity(opacity: 0.45, child: child));

    return hasDropdown ? TDropdown(items: item.items ?? [], triggerMode: TDropdownTriggerMode.tap, child: child) : child;
  }
}

class _BottomBarItemWidget extends StatelessWidget {
  final TBottomBarItem item;
  final bool isActive;
  final TVariant variant;
  final TBottomBarTextPosition textPosition;
  final Color? color;
  final double borderRadius;
  final VoidCallback? onTap;
  final TextStyle? textStyle;
  final double iconSize;
  final EdgeInsets padding;

  /// Emphasized items lift above the bar; a floating pill clips, so there they stay inside it.
  final bool raised;

  const _BottomBarItemWidget({
    required this.item,
    required this.isActive,
    required this.variant,
    required this.textPosition,
    this.color,
    required this.borderRadius,
    required this.onTap,
    this.textStyle,
    required this.iconSize,
    required this.padding,
    this.raised = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mColor = color ?? colors.primary;
    final wTheme = context.getWidgetTheme(variant, mColor);

    // Glass: the active highlight is a translucent accent wash; tonal/solid containers are opaque.
    final glass = TGlassStyle.resolve(context) != null;
    final highlightColor = !isActive
        ? Colors.transparent
        : (glass && wTheme.container.a != 0 ? mColor.withAlpha(colors.isDarkMode ? 80 : 50) : wTheme.container);
    final contentColor = isActive ? wTheme.onContainer : colors.onSurfaceVariant;
    final icon = isActive ? (item.activeIcon ?? item.icon) : item.icon;
    final mTextStyle = textStyle ??
        TextStyle(
          color: contentColor,
          fontWeight: isActive ? FontWeight.w400 : FontWeight.w300,
          fontSize: 11,
        );
    final rawIcon = TIcon.raw(icon, color: contentColor, size: iconSize);
    final iconWidget = item.badge == null ? rawIcon : TBadge(badge: item.badge, child: rawIcon);

    if (item.emphasized) return _buildEmphasized(context, mColor, mTextStyle);

    Widget content;

    switch (textPosition) {
      case TBottomBarTextPosition.rightActive:
        content = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            if (isActive) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  item.label,
                  style: mTextStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        );
        break;
      case TBottomBarTextPosition.bottomAlways:
      case TBottomBarTextPosition.bottomActive:
        final showLabel = textPosition == TBottomBarTextPosition.bottomAlways || isActive;
        content = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            if (showLabel) ...[
              const SizedBox(height: 4),
              Text(
                item.label,
                style: mTextStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        );
        break;
      case TBottomBarTextPosition.none:
        content = iconWidget;
        break;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      child: AnimatedContainer(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        duration: const Duration(milliseconds: 200),
        padding: padding,
        decoration: BoxDecoration(
          color: highlightColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: isActive && wTheme.outline != null ? Border.all(color: wTheme.outline!) : null,
        ),
        child: content,
      ),
    );
  }

  /// A raised circular primary action (e.g. the centre "Scan" button).
  Widget _buildEmphasized(BuildContext context, Color mColor, TextStyle labelStyle) {
    final colors = context.colors;
    final icon = isActive ? (item.activeIcon ?? item.icon) : item.icon;

    return Semantics(
      button: true,
      label: item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Transform.translate(
          offset: Offset(0, raised ? -10 : 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: raised ? 56 : 44,
                height: raised ? 56 : 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: mColor,
                  boxShadow: [
                    BoxShadow(color: mColor.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: TIcon(icon: icon, color: colors.onPrimary, size: iconSize + 2, padding: EdgeInsets.all(raised ? 12 : 8)),
              ),
              // Floating pill: the circle alone (the label is still read out through Semantics).
              if (raised) ...[
                const SizedBox(height: 2),
                Text(item.label, style: labelStyle.copyWith(color: mColor), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
