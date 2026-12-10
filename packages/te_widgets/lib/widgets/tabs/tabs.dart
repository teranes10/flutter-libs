import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';
import 'tab_flow.dart';
import 'tab_renderer.dart';

class TTabs<T> extends StatefulWidget {
  final List<TTab<T>> tabs;
  final TTabController<T>? controller;
  final T? selectedValue;
  final ValueChanged<T>? onTabChanged;
  final Color? borderColor;
  final Color? selectedColor;
  final Color? unselectedColor;
  final Color? disabledColor;
  final Color? indicatorColor;

  /// Color of the line under tabs that aren't selected, forming a continuous baseline the indicator sits on.
  /// Transparent (no baseline) when null.
  final Color? baselineColor;

  /// Font weight of the selected tab's text. Defaults to a light w400.
  final FontWeight? selectedFontWeight;
  final EdgeInsets? tabPadding;
  final double tabSpacing;
  final double tabRunSpacing;
  final double? indicatorWidth;
  final bool inline;

  /// Visual style. [TTabStyle.segmented] renders a pill-in-a-track control (horizontal only).
  final TTabStyle style;

  /// With [inline] horizontal tabs, share the available width evenly in a single row.
  final bool fill;
  final Axis axis;

  /// Vertical tabs: the icon beside the text instead of above it.
  final bool iconBesideText;

  /// Vertical tabs: the selected-tab stroke on the leading (left) edge instead of the trailing one.
  final bool indicatorAtStart;
  final bool scrollable;
  final bool showNavigationButtons;
  final bool wrap;

  /// On mobile, horizontal tabs flow into as many tabs per row as fit and each row
  /// is stretched to full width. Set to false to keep one tab per row.
  final bool flowOnMobile;
  final Widget Function(BuildContext, TTab<T>, bool, VoidCallback?)? tabBuilder;
  final Color? navigationButtonColor;
  final Color? navigationButtonBackgroundColor;

  const TTabs({
    super.key,
    required this.tabs,
    this.controller,
    this.selectedValue,
    this.onTabChanged,
    this.borderColor,
    this.selectedColor,
    this.unselectedColor,
    this.disabledColor,
    this.indicatorColor,
    this.baselineColor,
    this.selectedFontWeight,
    this.tabPadding,
    this.tabSpacing = 4,
    this.tabRunSpacing = 2,
    this.indicatorWidth = 1,
    this.inline = false,
    this.style = TTabStyle.underline,
    this.fill = false,
    this.axis = Axis.horizontal,
    this.iconBesideText = false,
    this.indicatorAtStart = false,
    this.scrollable = false,
    this.showNavigationButtons = true,
    this.wrap = false,
    this.flowOnMobile = true,
    this.tabBuilder,
    this.navigationButtonColor,
    this.navigationButtonBackgroundColor,
  }) : assert(!wrap || !scrollable, 'Wrap and scrollable are mutually exclusive');

  @override
  State<TTabs<T>> createState() => _TTabsState<T>();
}

class _TTabsState<T> extends State<TTabs<T>> {
  final ScrollController _scrollController = ScrollController();
  // One key per tab — used only for ensureVisible, not for width measurement.
  final Map<T, GlobalKey> _tabKeys = {};

  bool _canScrollStart = false;
  bool _canScrollEnd = false;
  bool _showArrows = false;

  @override
  void initState() {
    super.initState();
    _syncKeys();
    _scrollController.addListener(_updateScrollButtons);
    widget.controller?.addListener(_onControllerChanged);
    if (widget.scrollable) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateScrollButtons();
        _scrollToSelected();
      });
    }
  }

  @override
  void didUpdateWidget(TTabs<T> old) {
    super.didUpdateWidget(old);

    if (old.tabs != widget.tabs) _syncKeys();

    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }

    // Scroll to newly-selected tab whenever selection changes.
    final oldSel = old.controller?.value ?? old.selectedValue;
    final newSel = widget.controller?.value ?? widget.selectedValue;
    if (newSel != oldSel && widget.scrollable) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    _scrollController.removeListener(_updateScrollButtons);
    _scrollController.dispose();
    super.dispose();
  }

  void _syncKeys() {
    // Preserve existing keys so GlobalKey identity is stable across rebuilds.
    final next = <T, GlobalKey>{};
    for (final tab in widget.tabs) {
      next[tab.value] = _tabKeys[tab.value] ?? GlobalKey();
    }
    _tabKeys
      ..clear()
      ..addAll(next);
  }

  void _onControllerChanged() {
    setState(() {});
    if (widget.scrollable) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
    }
  }

  void _updateScrollButtons() {
    // `.position` throws if the controller is attached to zero or more than
    // one scroll view — the latter can happen transiently during a route
    // transition where an outgoing and incoming subtree briefly coexist.
    // `hasClients` alone only guarantees "at least one", so guard on the
    // exact count via `positions` instead.
    if (!mounted || _scrollController.positions.length != 1) return;
    final pos = _scrollController.position;
    setState(() {
      _showArrows = pos.maxScrollExtent > 0;
      _canScrollStart = pos.pixels > pos.minScrollExtent;
      _canScrollEnd = pos.pixels < pos.maxScrollExtent;
    });
  }

  /// The only scroll-to-tab logic you need.
  /// Scrollable.ensureVisible handles coordinate space, padding, and clamping.
  void _scrollToSelected() {
    final sel = widget.controller?.value ?? widget.selectedValue;
    if (sel == null) return;
    final key = _tabKeys[sel];
    final ctx = key?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  void _scrollBy(double delta) {
    if (_scrollController.positions.length != 1) return;
    final target = (_scrollController.offset + delta).clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onSelectTab(TTab<T> tab) async {
    if (widget.controller != null) {
      await widget.controller!.selectTab(tab.value);
      if (widget.controller!.value == tab.value) {
        widget.onTabChanged?.call(tab.value);
      }
    } else {
      widget.onTabChanged?.call(tab.value);
    }
  }

  Widget _buildTab(BuildContext context, TTab<T> tab, ColorScheme colors) {
    final sel = widget.controller?.value ?? widget.selectedValue ?? (widget.tabs.isNotEmpty ? widget.tabs.first.value : null);
    final isSelected = sel == tab.value;
    final key = _tabKeys[tab.value]!;
    final onTap = tab.isEnabled ? () => _onSelectTab(tab) : null;

    if (widget.tabBuilder != null) {
      return KeyedSubtree(
        key: key,
        child: widget.tabBuilder!(context, tab, isSelected, onTap),
      );
    }

    final tabWidget = TabRenderer.buildDefaultTab<T>(
      context: context,
      tab: tab,
      isSelected: isSelected,
      colors: colors,
      tabKey: key,
      axis: widget.axis,
      tabPadding: widget.tabPadding,
      indicatorWidth: widget.indicatorWidth,
      selectedColor: widget.selectedColor,
      unselectedColor: widget.unselectedColor,
      disabledColor: widget.disabledColor,
      indicatorColor: widget.indicatorColor,
      baselineColor: widget.baselineColor,
      selectedFontWeight: widget.selectedFontWeight,
      controller: widget.controller,
      onTab: onTap,
      style: widget.style,
      iconBesideText: widget.iconBesideText,
      indicatorAtStart: widget.indicatorAtStart,
    );

    // Horizontal full-width mode uses TAlignedRow, which handles child expansion internally.
    // Wrapping with Expanded causes ParentDataWidget errors because TAlignedRow is not a Flex.
    return tabWidget;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final borderColor = widget.borderColor ?? Colors.transparent;
    final navColor = widget.navigationButtonColor ?? colors.onSurface;
    final navBg = widget.navigationButtonBackgroundColor ?? colors.surfaceContainer;

    final tabWidgets = [
      for (final tab in widget.tabs.authorized(context)) _buildTab(context, tab, colors),
    ];

    if (widget.style == TTabStyle.segmented && widget.axis == Axis.horizontal) {
      final liquid = TGlassStyle.resolve(context)?.isLiquid == true;
      final track = Container(
        padding: const EdgeInsets.all(3),
        decoration: TGlassStyle.resolve(context) != null
            // Glass: a faint wash with a visible edge; the opaque dim track reads as a slab over the backdrop.
            ? BoxDecoration(
                color: colors.onSurface.withAlpha(colors.isDarkMode ? 22 : 18),
                // Liquid: the lens rim (below) replaces the plain edge.
                border: Border.all(color: liquid ? Colors.transparent : TGlassStyle.resolve(context)!.fieldEdge(context).withAlpha(120)),
                borderRadius: BorderRadius.circular(11),
              )
            : BoxDecoration(color: colors.surfaceDim, borderRadius: BorderRadius.circular(11)),
        child: Row(
          mainAxisSize: widget.fill ? MainAxisSize.max : MainAxisSize.min,
          spacing: widget.tabSpacing,
          children: [
            for (final t in tabWidgets) Flexible(fit: widget.fill ? FlexFit.tight : FlexFit.loose, child: t),
          ],
        ),
      );
      return TGlassRim(borderRadius: BorderRadius.circular(11), child: track);
    }

    Widget body;

    if (widget.scrollable) {
      final showButtons = widget.showNavigationButtons && context.isDesktopPlatform && _showArrows;

      Widget scrollView = NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollButtons());
          return false;
        },
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: widget.axis,
          child: widget.axis == Axis.horizontal
              ? Padding(
                  padding: showButtons ? const EdgeInsets.symmetric(horizontal: 39) : EdgeInsets.zero,
                  child: Row(spacing: widget.tabSpacing, children: tabWidgets),
                )
              : Padding(
                  padding: showButtons ? const EdgeInsets.symmetric(vertical: 39) : EdgeInsets.zero,
                  child: IntrinsicWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: widget.tabSpacing,
                      children: tabWidgets,
                    ),
                  ),
                ),
        ),
      );

      if (_showArrows) {
        scrollView = ShaderMask(
          shaderCallback: (bounds) {
            final isHorizontal = widget.axis == Axis.horizontal;
            // Fade extent as a fraction of the viewport, step-reduced opacity toward the edge.
            // Center 50% fully opaque; each outer 25% fades down to 30% opacity at the edge.
            const fadeFraction = 0.25;
            final startStop = _canScrollStart ? fadeFraction : 0.0;
            final endStop = _canScrollEnd ? 1.0 - fadeFraction : 1.0;
            final edge = Colors.black.withValues(alpha: 0.3);
            return LinearGradient(
              begin: isHorizontal ? Alignment.centerLeft : Alignment.topCenter,
              end: isHorizontal ? Alignment.centerRight : Alignment.bottomCenter,
              colors: [
                edge,
                Colors.black,
                Colors.black,
                edge,
              ],
              stops: [0.0, startStop, endStop, 1.0],
            ).createShader(bounds);
          },
          blendMode: BlendMode.dstIn,
          child: scrollView,
        );
      }

      if (showButtons) {
        body = Stack(
          clipBehavior: Clip.none,
          children: [
            scrollView,
            if (widget.axis == Axis.horizontal) ...[
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Center(
                    child: TIcon(
                        shadow: !_canScrollStart
                            ? null
                            : [
                                BoxShadow(color: colors.shadow.withAlpha(15), offset: const Offset(4, 0), blurRadius: 20, spreadRadius: -4),
                                BoxShadow(color: colors.shadow.withAlpha(30), offset: const Offset(2, 0), blurRadius: 9, spreadRadius: -2),
                              ],
                        background: !_canScrollStart ? null : navBg,
                        icon: HugeIcons.strokeRoundedArrowLeft01,
                        size: 20,
                        onTap: !_canScrollStart ? null : () => _scrollBy(-200),
                        color: _canScrollStart ? navColor : navColor.o(0.4),
                        borderRadius: BorderRadius.circular(100))),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Center(
                    child: TIcon(
                        shadow: !_canScrollEnd
                            ? null
                            : [
                                BoxShadow(
                                    color: colors.shadow.withAlpha(15), offset: const Offset(-4, 0), blurRadius: 20, spreadRadius: -4),
                                BoxShadow(color: colors.shadow.withAlpha(30), offset: const Offset(-2, 0), blurRadius: 9, spreadRadius: -2),
                              ],
                        background: !_canScrollEnd ? null : navBg,
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        size: 20,
                        onTap: !_canScrollEnd ? null : () => _scrollBy(200),
                        color: _canScrollEnd ? navColor : navColor.o(0.4),
                        borderRadius: BorderRadius.circular(100))),
              )
            ] else ...[
              Positioned(
                top: 4,
                left: 0,
                right: 0,
                child: Center(
                  child: Material(
                    type: MaterialType.circle,
                    elevation: 4,
                    shadowColor: colors.shadow.o(0.35),
                    color: navBg,
                    child: TIcon(
                        icon: HugeIcons.strokeRoundedArrowUp01,
                        size: 20,
                        onTap: () => _scrollBy(-200),
                        color: _canScrollStart ? navColor : navColor.o(0.4),
                        borderRadius: BorderRadius.circular(100)),
                  ),
                ),
              ),
              Positioned(
                bottom: 4,
                left: 0,
                right: 0,
                child: Center(
                  child: Material(
                    type: MaterialType.circle,
                    elevation: 4,
                    shadowColor: colors.shadow.o(0.35),
                    color: navBg,
                    child: TIcon(
                        icon: HugeIcons.strokeRoundedArrowDown01,
                        size: 20,
                        onTap: () => _scrollBy(200),
                        color: _canScrollEnd ? navColor : navColor.o(0.4),
                        borderRadius: BorderRadius.circular(100)),
                  ),
                ),
              ),
            ],
          ],
        );
      } else {
        body = scrollView;
      }
    } else if (widget.wrap && widget.inline) {
      body = Wrap(
        direction: widget.axis,
        spacing: widget.tabSpacing,
        runSpacing: widget.tabRunSpacing,
        children: tabWidgets,
      );
    } else if (widget.inline) {
      body = widget.axis == Axis.horizontal
          // Same structure in both modes so keyed tabs are reparented, not duplicated, when `fill` toggles.
          ? Row(
              mainAxisSize: widget.fill ? MainAxisSize.max : MainAxisSize.min,
              spacing: widget.tabSpacing,
              children: [
                for (final t in tabWidgets) Flexible(fit: widget.fill ? FlexFit.tight : FlexFit.loose, child: t),
              ],
            )
          : IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: widget.tabSpacing,
                children: tabWidgets,
              ),
            );
    } else if (widget.axis == Axis.horizontal && (widget.wrap || (widget.flowOnMobile && context.isMobile))) {
      body = TTabFlow(spacing: widget.tabSpacing, runSpacing: widget.tabRunSpacing, fill: widget.fill, children: tabWidgets);
    } else {
      // Full-width (or full stretch for vertical)
      body = widget.axis == Axis.horizontal
          ? TAlignedRow(
              spacing: widget.tabSpacing,
              left: tabWidgets,
              wrapperModeThreshold: 0,
              wrapperExpanded: true,
            )
          : IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: widget.tabSpacing,
                children: tabWidgets,
              ),
            );
    }

    final border =
        widget.axis == Axis.horizontal ? Border(bottom: BorderSide(color: borderColor)) : Border(right: BorderSide(color: borderColor));

    return Container(
      decoration: BoxDecoration(border: border),
      child: body,
    );
  }
}
