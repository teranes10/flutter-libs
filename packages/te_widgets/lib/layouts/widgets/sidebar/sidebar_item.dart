import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:te_widgets/te_widgets.dart';

class TSidebarItemWidget extends StatefulWidget {
  final TSidebarItem item;
  final bool isMinimized;
  final int level;
  final TSidebarTheme theme;
  final double? maxWidth;
  final Function(TSidebarItem)? onTap;

  const TSidebarItemWidget({
    super.key,
    required this.item,
    this.isMinimized = false,
    this.level = 0,
    required this.theme,
    this.maxWidth,
    this.onTap,
  });

  @override
  State<TSidebarItemWidget> createState() => _SidebarItemWidgetState();
}

class _SidebarItemWidgetState extends State<TSidebarItemWidget> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;
  late Animation<double> _rotationAnimation;

  bool _isExpanded = false;
  bool _isHovered = false;
  Timer? _hoverTimer;

  final OverlayPortalController _overlayController = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _isExpanded = widget.item.initiallyExpanded;
    if (_isExpanded) _animationController.value = 1.0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateExpansionState();
  }

  @override
  void dispose() {
    _hoverTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(duration: widget.theme.animationDuration, vsync: this);
    _slideAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeInOutCubic);
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(_slideAnimation);
  }

  void _updateExpansionState() {
    final currentRoute = _getCurrentRoute();
    final shouldExpand = widget.item.initiallyExpanded || widget.item.containsRoute(currentRoute);

    if (shouldExpand != _isExpanded && !widget.isMinimized && widget.item.hasVisibleChildrenIn(context)) {
      if (shouldExpand && _shouldShowOverlayBecauseMaxWidth()) return;
      _setExpanded(shouldExpand);
    }
  }

  String _getCurrentRoute() {
    try {
      return GoRouterState.of(context).matchedLocation;
    } catch (e) {
      return ModalRoute.of(context)?.settings.name ?? '/';
    }
  }

  void _setExpanded(bool expanded) {
    setState(() {
      _isExpanded = expanded;
      if (_isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  bool _shouldShowOverlayBecauseMaxWidth() {
    if (widget.maxWidth == null) return false;
    double maxItemWidth = 0.0;
    final textStyle = TextStyle(fontSize: widget.theme.fontSize, fontWeight: FontWeight.w300);
    final baseWidth = 56.0 + ((widget.level + 1) * 36.0);

    for (var child in widget.item.visibleChildrenIn(context)) {
      if (child.isHiddenIn(context)) continue;
      double itemWidth = baseWidth;
      if (child.icon != null) itemWidth += 30.0;
      if (child.text != null) {
        final tp = TextPainter(text: TextSpan(text: child.text, style: textStyle), textDirection: TextDirection.ltr)..layout();
        itemWidth += tp.width;
      }
      if (child.hasVisibleChildrenIn(context)) itemWidth += 24.0;
      if (itemWidth > maxItemWidth) maxItemWidth = itemWidth;
    }

    return maxItemWidth > widget.maxWidth!;
  }

  bool get _isNavigable => (widget.item.page != null || widget.item.builder != null || widget.item.tabs) && widget.item.route != null;

  void _handleTap() {
    if (widget.item.hasVisibleChildrenIn(context) && !widget.isMinimized) {
      if (_isNavigable || widget.item.onTap != null) {
        _navigateAndExecute();
      } else if (_shouldShowOverlayBecauseMaxWidth()) {
        _showPopup();
      } else {
        _toggleExpanded();
      }
    } else {
      if (_isNavigable || widget.item.onTap != null) {
        _navigateAndExecute();
      }
    }
  }

  void _toggleExpanded() {
    if (widget.isMinimized || _shouldShowOverlayBecauseMaxWidth()) return;
    _setExpanded(!_isExpanded);
    widget.item.onTap?.call();
  }

  void _navigateAndExecute() {
    widget.item.tap(context);
    TMenuOverlayController.hideAll();
    widget.onTap?.call(widget.item);
  }

  void _onHoverEnter() {
    setState(() => _isHovered = true);
    if (widget.isMinimized) _scheduleOverlayShow();
  }

  void _onHoverExit() {
    setState(() => _isHovered = false);
    _hoverTimer?.cancel();
    if (widget.isMinimized) TMenuOverlayController.scheduleHide();
  }

  void _scheduleOverlayShow() {
    _hoverTimer?.cancel();
    _hoverTimer = Timer(widget.theme.showDelay, () {
      if (mounted && _isHovered && (widget.item.hasVisibleChildrenIn(context) || widget.item.text != null)) {
        _showPopup();
      }
    });
  }

  void _showPopup() {
    TMenuOverlayController.hideAll();
    TMenuOverlayController.show(1, _overlayController);
  }

  /// Glass mode: a primary tint instead of the opaque container, so the backdrop shows through.
  Color _activeBg(BuildContext context) => TGlassStyle.resolve(context) != null
      ? context.colors.primary.withAlpha(context.colors.isDarkMode ? 90 : 48)
      : widget.theme.activeBackgroundColor;

  @override
  Widget build(BuildContext context) {
    if (widget.item.isHiddenIn(context)) return const SizedBox.shrink();

    if (widget.item.isGroup) return _buildGroup();

    final currentRoute = _getCurrentRoute();
    final isCurrentRoute = widget.item.isRouteActive(currentRoute);
    final containsCurrentRoute = widget.item.containsRoute(currentRoute);

    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _overlayController,
      overlayChildBuilder: (context, layoutInfo) => _buildPopup(context, layoutInfo, currentRoute),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMainItem(isCurrentRoute, containsCurrentRoute),
          if (widget.item.hasVisibleChildrenIn(context) && !widget.isMinimized) _buildChildren(),
        ],
      ),
    );
  }

  /// shadcn-style group: a text label with children always listed inline
  /// (no collapse, no popup). When the sidebar is minimized the label becomes
  /// a thin divider and children stay as icons.
  Widget _buildGroup() {
    final children = widget.item.visibleChildrenIn(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.item.showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Divider(height: 1, color: widget.theme.borderColor),
          ),
        if (!widget.isMinimized)
          TMenuGroupLabel(
            text: widget.item.text,
            theme: widget.theme,
            padding: EdgeInsets.fromLTRB(widget.theme.itemPadding.left + 8, 12, 12, 4),
          ),
        for (final child in children)
          TSidebarItemWidget(
            item: child,
            maxWidth: widget.maxWidth,
            isMinimized: widget.isMinimized,
            level: widget.level,
            theme: widget.theme,
            onTap: widget.onTap,
          ),
      ],
    );
  }

  Widget _buildPopup(BuildContext context, OverlayChildLayoutInfo layoutInfo, String currentRoute) {
    final constraints = TPopupConstraints.calculate(
      context,
      targetSize: layoutInfo.childSize,
      transform: layoutInfo.childPaintTransform,
      inputConstraints: widget.theme.boxConstraints,
      popupAlignment: widget.theme.alignment,
      alignment: FractionalOffset.topLeft,
    );

    final content = widget.item.hasVisibleChildrenIn(context)
        ? TMenuOverlayPanel<TSidebarItem>(
            items: widget.item.visibleChildrenIn(context),
            level: 1,
            theme: widget.theme,
            isActive: (i) => i.isRouteActive(currentRoute),
            containsActive: (i) => i.containsRoute(currentRoute),
            onItemTap: widget.onTap,
          )
        : TMenuTooltip(
            text: widget.item.text ?? '',
            onTap: widget.item.isClickableIn(context) ? _navigateAndExecute : null,
          );

    return Stack(
      children: [
        CustomSingleChildLayout(
          delegate: PopupPositionDelegate(
            constraints: constraints,
            alignment: widget.theme.secondaryAlignment,
            offset: widget.theme.secondaryOffset,
          ),
          child: content,
        ),
      ],
    );
  }

  Widget _buildMainItem(bool isCurrentRoute, bool containsCurrentRoute) {
    final colors = context.colors;

    if (widget.isMinimized) {
      final color = widget.theme.getItemColor(
        isActive: isCurrentRoute,
        containsActive: containsCurrentRoute,
        isHovered: _isHovered,
      );

      return MouseRegion(
        onEnter: (_) => _onHoverEnter(),
        onExit: (_) => _onHoverExit(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: InkWell(
              onTap: _handleTap,
              hoverColor: Colors.transparent,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              customBorder: const CircleBorder(),
              child: TContainer(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                // The active colour is already glass-tuned; the idle one is made translucent by TContainer.
                glassColor: isCurrentRoute ? _activeBg(context) : null,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCurrentRoute ? _activeBg(context) : colors.surfaceContainerHigh,
                ),
                child: widget.item.icon != null
                    ? TIcon(icon: widget.item.icon, size: widget.theme.iconSize, color: color)
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      );
    }

    return MouseRegion(
      onEnter: (_) => _onHoverEnter(),
      onExit: (_) => _onHoverExit(),
      child: InkWell(
        onTap: _handleTap,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: widget.level == 0 ? widget.theme.itemPadding : widget.theme.childPadding,
          margin: isCurrentRoute ? const EdgeInsets.fromLTRB(12, 8, 12, 8) : const EdgeInsets.only(left: 12, right: 12),
          decoration: BoxDecoration(
            color: isCurrentRoute ? _activeBg(context) : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: _buildItemContent(isCurrentRoute, containsCurrentRoute),
        ),
      ),
    );
  }

  Widget _buildItemContent(bool isCurrentRoute, bool containsCurrentRoute) {
    final color = widget.theme.getItemColor(isActive: isCurrentRoute, containsActive: containsCurrentRoute, isHovered: _isHovered);

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        if (widget.item.icon != null) TIcon(icon: widget.item.icon, size: widget.theme.iconSize, color: color),
        if (widget.item.text != null) ...[
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.item.text!,
              style: TextStyle(
                fontSize: widget.theme.fontSize,
                fontWeight: isCurrentRoute ? FontWeight.w400 : FontWeight.w300,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
        if (widget.item.hasVisibleChildrenIn(context)) ...[
          const SizedBox(width: 14),
          _buildExpandIcon(color),
        ],
      ],
    );
  }

  Widget _buildExpandIcon(Color color) {
    return AnimatedBuilder(
      animation: _rotationAnimation,
      builder: (context, child) {
        return Transform.rotate(
          angle: _rotationAnimation.value * 3.14159,
          child: TIcon.raw(widget.theme.expandIcon ?? HugeIcons.strokeRoundedArrowDown01, size: widget.theme.expandIconSize, color: color),
        );
      },
    );
  }

  Widget _buildChildren() {
    final visibleChildren = widget.item.visibleChildrenIn(context);
    if (visibleChildren.isEmpty) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        if (_animationController.isDismissed) return const SizedBox.shrink();
        return child!;
      },
      child: SizeTransition(
        // ignore: deprecated_member_use
        axisAlignment: 1.0,
        sizeFactor: _slideAnimation,
        child: Padding(
          padding: EdgeInsets.only(
            left: widget.level == 0 ? widget.theme.itemPadding.left * 4.6 : (widget.theme.childPadding.left * 4.6),
          ),
          child: Container(
            decoration: BoxDecoration(border: Border(left: BorderSide(color: widget.theme.borderColor, width: 1))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: visibleChildren.map((child) {
                return TSidebarItemWidget(
                  item: child,
                  maxWidth: widget.maxWidth,
                  isMinimized: false,
                  level: widget.level + 1,
                  theme: widget.theme,
                  onTap: (child) => widget.onTap?.call(child),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
