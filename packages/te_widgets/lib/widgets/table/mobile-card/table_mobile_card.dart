import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// A card representation of a table row for mobile views.
///
/// `TTableMobileCard` transforms a table row into a self-contained card
/// displaying key-value pairs. It supports:
/// - Expandable details
/// - Selection checkbox
/// - Custom styling
class TTableMobileCard<T, K> extends StatelessWidget {
  /// The index of the item.
  final int index;

  /// The list item data.
  final TListItem<T, K> item;

  /// The table headers definitions.
  final List<TTableHeader<T, K>> headers;

  /// Theme for the mobile card.
  final TTableMobileCardTheme? theme;

  /// Optional fixed width.
  final double? width;

  //expandable
  /// Whether the card is expandable.
  final bool expandable;

  /// Whether to render the leading expand/collapse icon.
  final bool showExpandIcon;

  /// Whether the card is currently expanded.
  final bool isExpanded;
  final bool isDetailExpanded;

  /// Callback when expansion toggles.
  final VoidCallback? onExpansionChanged;

  /// Content to show when expanded.
  final Widget? expandedContent;

  /// The expansion mode for details (bottom, side, dialog, page).
  final TTableExpansionMode expansionMode;

  /// Whether expansion happens on the side.
  final bool expandSide;

  /// Custom icon for collapsed state.
  final dynamic expandIcon;

  /// Custom icon for expanded state.
  final dynamic collapseIcon;

  //selectable
  /// Whether the card is selectable.
  final bool selectable;

  /// Whether the card is selected.
  final bool isSelected;

  /// Callback when selection toggles.
  final VoidCallback? onSelectionChanged;

  /// When non-null, a trailing delete icon is shown and calls this.
  final VoidCallback? onRemove;

  /// Callback when card is tapped.
  final VoidCallback? onTap;

  /// Custom background color for the card.
  final Color? backgroundColor;

  /// Status bar on the leading edge (see [TTable.rowAccentBuilder]).
  final Color? accentColor;

  /// Renders only the card content, without the card surface, margin or built-in tree chevron/indent.
  /// Used inside a [TTreeCard] which supplies the surface and the tree connectors.
  final bool bare;

  /// Creates a mobile table card.
  const TTableMobileCard({
    super.key,
    required this.index,
    required this.item,
    required this.headers,
    this.theme,
    this.width,

    //expandable
    this.expandable = false,
    this.showExpandIcon = true,
    this.isExpanded = false,
    this.isDetailExpanded = false,
    this.onExpansionChanged,
    this.expandedContent,
    this.expansionMode = TTableExpansionMode.bottom,
    this.expandSide = false,
    this.expandIcon,
    this.collapseIcon,

    //selectable
    this.selectable = false,
    this.isSelected = false,
    this.onSelectionChanged,
    this.onTap,
    this.onRemove,
    this.backgroundColor,
    this.accentColor,
    this.bare = false,
  });

  dynamic _getDetailExpandIcon(TTableExpansionMode mode, bool isExpanded) {
    if (isExpanded && collapseIcon != null) return collapseIcon;
    if (!isExpanded && expandIcon != null) return expandIcon;

    switch (mode) {
      case TTableExpansionMode.dialog:
        return isExpanded ? HugeIcons.strokeRoundedCancel01 : HugeIcons.strokeRoundedArrowUp02;
      case TTableExpansionMode.sideOverlay:
        return isExpanded ? HugeIcons.strokeRoundedCancel01 : HugeIcons.strokeRoundedArrowUpRight01;
      case TTableExpansionMode.side:
        return isExpanded ? HugeIcons.strokeRoundedArrowLeft01 : HugeIcons.strokeRoundedArrowRight01;
      case TTableExpansionMode.page:
        return isExpanded ? HugeIcons.strokeRoundedCancel01 : HugeIcons.strokeRoundedLinkForward;
      case TTableExpansionMode.bottom:
        return isExpanded ? HugeIcons.strokeRoundedArrowUp01 : HugeIcons.strokeRoundedArrowDown01;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wTheme = theme ?? TTableScope.maybeOf(context)?.theme?.mobileCardTheme ?? context.theme.tableTheme.mobileCardTheme;

    final states = <WidgetState>{if (isSelected) WidgetState.selected};
    final resolvedBgColor = backgroundColor ?? wTheme.backgroundColor.resolve(states);

    final controller = TTableScope.maybeOf(context)?.controller;
    final isDense = TTableScope.maybeOf(context)?.dense ?? false;
    final indentWidth = item.level * 16.0;

    final cardMargin = wTheme.margin.copyWith(
      left: wTheme.margin.left + indentWidth,
    );

    final isTreeMode = !bare && ((controller?.isHierarchical ?? false) || item.level > 0 || item.hasChildren);

    final mappedKeyValues = TKeyValue.mapHeaders(context, headers, item, index);
    if (isTreeMode && mappedKeyValues.isNotEmpty) {
      final firstKv = mappedKeyValues.first;
      final originalWidget = firstKv.widget ?? Text(firstKv.value ?? '', style: wTheme.valueStyle);
      mappedKeyValues[0] = TKeyValue(
        firstKv.key,
        widget: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (item.hasChildren) ...[
              Builder(builder: (ctx) {
                final isTreeExpanded = controller?.isExpanded(item.key) ?? false;
                final isAutoMode = controller?.expansionMode == TExpansionMode.auto;

                Widget iconWidget = GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    controller?.toggleExpansion(item.key);
                  },
                  onDoubleTap: isAutoMode
                      ? () {
                          controller?.toggleExpandDescendants(item.key);
                        }
                      : null,
                  child: TIcon(
                    icon: isTreeExpanded ? HugeIcons.strokeRoundedArrowDown01 : HugeIcons.strokeRoundedArrowRight01,
                    size: isDense ? 18 : 20,
                    padding: const EdgeInsets.all(1),
                    color: colors.onSurfaceVariant,
                    background: TGlassStyle.frost(context, colors.surfaceContainerLow),
                    active: isTreeExpanded,
                  ),
                );

                return iconWidget;
              }),
              const SizedBox(width: 4),
            ],
            Flexible(child: originalWidget),
          ],
        ),
      );
    }

    final content = _buildContent(context, wTheme, colors, mappedKeyValues, isDense);
    if (bare) return content;

    final hover = colors.onSurface.withAlpha(12);
    final activeTint = colors.onSurface.withAlpha(6); // lighter than hover
    final active = TTableCellScope.maybeOf(context);

    Widget buildCard(Color bg) => TCard(
          accentColor: accentColor,
          accentSide: TCardAccentSide.start,
          margin: cardMargin,
          elevation: wTheme.elevation,
          borderRadius: wTheme.borderRadius,
          backgroundColor: bg,
          shadowLevel: TCardShadow.sm,
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
          // A non-null tap keeps the InkWell enabled; the tint itself is painted via [bg].
          onTap: () {
            // Editable tables: tapping the card switches every editable field to its input.
            if (active != null && !(active.value?.startsWith('${item.key}_') ?? false)) active.value = '${item.key}_';
            onTap?.call();
          },
          mouseCursor: onTap == null && active == null ? SystemMouseCursors.basic : null,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          splashColor: Colors.transparent,
          focusColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: content,
        );

    return TTableRowHover(
      builder: (hovered) {
        if (active == null) return buildCard(hovered ? Color.alphaBlend(hover, resolvedBgColor) : resolvedBgColor);
        return ValueListenableBuilder<String?>(
          valueListenable: active,
          builder: (_, v, __) {
            final isActive = v?.startsWith('${item.key}_') ?? false;
            return buildCard(Color.alphaBlend(hovered ? hover : (isActive ? activeTint : Colors.transparent), resolvedBgColor));
          },
        );
      },
    );
  }

  Widget _buildContent(
      BuildContext context, TTableMobileCardTheme wTheme, ColorScheme colors, List<TKeyValue> mappedKeyValues, bool isDense) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: wTheme.padding,
          child: TKeyValueSection(
            theme: wTheme,
            mode: wTheme.mode,
            values: [
              if (TTableScope.maybeOf(context)?.controller.reorderable ?? false)
                TKeyValue(
                  "",
                  widget: TDragHandle(index: index, size: 14, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)),
                  alignment: Alignment.topLeft,
                ),
              if (selectable)
                TKeyValue(
                  "",
                  widget: TCheckbox(
                    value: isSelected,
                    onValueChanged: (value) => onSelectionChanged?.call(),
                  ),
                  alignment: Alignment.topLeft,
                ),
              ...mappedKeyValues,
              if (onRemove != null)
                TKeyValue(
                  "",
                  widget: TIcon(
                    icon: HugeIcons.strokeRoundedDelete02,
                    size: isDense ? 16 : 18,
                    padding: const EdgeInsets.all(4),
                    color: colors.error,
                    onTap: onRemove,
                  ),
                  alignment: Alignment.bottomRight,
                ),
              if (expandable && showExpandIcon)
                TKeyValue(
                  "",
                  widget: Builder(builder: (context) {
                    return TIcon(
                      icon: _getDetailExpandIcon(expansionMode, isDetailExpanded),
                      size: isDense ? 18 : 20,
                      color: colors.onSurfaceVariant,
                      background: TGlassStyle.frost(context, colors.surfaceContainerLow),
                      padding: isDense ? const EdgeInsets.all(2) : const EdgeInsets.all(3),
                      borderRadius: BorderRadius.circular(20),
                      active: isDetailExpanded,
                      onTap: onExpansionChanged,
                    );
                  }),
                  alignment: Alignment.bottomRight,
                )
            ],
          ),
        ),
        if (isDetailExpanded && !expandSide && expandedContent != null) Padding(padding: wTheme.padding, child: expandedContent!),
      ],
    );
  }
}
