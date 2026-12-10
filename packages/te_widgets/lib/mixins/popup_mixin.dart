import 'dart:async';
import 'dart:ui' show SemanticsHitTestBehavior;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// Display mode options for a popup.
enum TPopupMode {
  anchored,
  centered,
  page,
}

/// Mixin for widgets that display a popup or dropdown.
mixin TPopupMixin {
  /// Whether the popup is disabled.
  bool get disabled;

  /// Preferred alignment of the popup.
  TPopupAlignment get popupAlignment => TPopupAlignment.bottomLeft;

  /// Offset from the target widget.
  double get offset => 8;

  /// Whether to show a close button in the popup.
  bool get showCloseButton => true;

  /// Callback when popup shows.
  VoidCallback? get onShow;

  /// Callback when popup hides.
  VoidCallback? get onHide;

  /// Preferred display mode of the popup.
  TPopupMode? get popupMode => null;
}

/// State mixin for managing popup overlay logic.
///
/// Handles overlay creation, positioning, and dismissal.
mixin TPopupStateMixin<T extends StatefulWidget> on State<T> {
  late final TPopupMixin _widget = widget as TPopupMixin;

  final OverlayPortalController _overlayController = OverlayPortalController();

  final GlobalKey _dropdownTargetKey = GlobalKey();
  final GlobalKey _contentKey = GlobalKey();

  bool _isOverlayVisible = false;

  /// Runs for a moment after the popup opens (see [keepFocusWhileOpening]).
  Timer? _opening;

  /// Whether the popup persists when tapping outside (defaults to false).
  bool get persistent => false;

  /// Whether the popup is currently visible.
  bool get isPopupShowing => _isOverlayVisible;

  /// The effective display mode of the popup.
  TPopupMode get effectivePopupMode {
    final mode = _widget.popupMode;
    if (mode != null) return mode;
    final isMobile = MediaQuery.of(context).isMobile;
    if (isMobile && (widget is TSelect || widget is TMultiSelect)) {
      return TPopupMode.page;
    }
    return isMobile ? TPopupMode.centered : TPopupMode.anchored;
  }

  /// Whether to use centered overlay mode.
  bool get shouldCenteredOverlay => effectivePopupMode == TPopupMode.centered;

  static const _defaultSize = 100.0;

  /// Minimum width of the popup content.
  double get contentMinWidth => _defaultSize;

  /// Minimum height of the popup content.
  double get contentMinHeight => _defaultSize;

  /// Maximum width of the popup content.
  double? get contentMaxWidth => null;

  /// Maximum height of the popup content.
  double? get contentMaxHeight => null;

  /// Returns the content widget to display in the popup.
  Widget getContentWidget(BuildContext context);

  /// Optional sticky bottom footer widget displayed in page mode.
  Widget? getPopupFooter(BuildContext context) => null;

  /// Dynamic page title for page mode.
  String get popupTitle {
    if (widget is TInputFieldMixin) {
      return (widget as TInputFieldMixin).label ?? '';
    }
    return '';
  }

  /// Shows the popup.
  void showPopup(BuildContext context) {
    if (_widget.disabled || isPopupShowing) return;
    _opening?.cancel();
    _opening = Timer(const Duration(milliseconds: 500), () {});
    if (effectivePopupMode == TPopupMode.page) {
      _isOverlayVisible = true;
      _widget.onShow?.call();
      Navigator.of(context)
          .push(
        MaterialPageRoute(
          builder: (ctx) => TPageWrapper(
            title: popupTitle,
            onBackPressed: () {
              hidePopup();
            },
            footer: getPopupFooter(ctx),
            child: getContentWidget(ctx),
          ),
        ),
      )
          .then((_) {
        if (mounted && _isOverlayVisible) {
          setState(() {
            _isOverlayVisible = false;
          });
          _widget.onHide?.call();
        }
      });
    } else {
      _overlayController.show();
      _isOverlayVisible = true;
      _widget.onShow?.call();
    }
  }

  /// Hides the popup.
  void hidePopup() {
    if (!isPopupShowing) return;
    if (effectivePopupMode == TPopupMode.page) {
      _isOverlayVisible = false;
      Navigator.of(context).pop();
    } else {
      _overlayController.hide();
      _isOverlayVisible = false;
      _widget.onHide?.call();
    }
  }

  /// For a popup opened from a text field (a searchable select): call it when the field loses focus. On the web, with semantics on, mounting
  /// the overlay can drop the field's text input for a moment, which the browser reports as a blur, so the field could not be typed into.
  /// A blur within the first moment of opening is that, not the user leaving: this gives the field its focus back after the frame and
  /// returns true (the caller then ignores the blur). Later blurs return false.
  bool keepFocusWhileOpening() {
    if (!isPopupShowing || !(_opening?.isActive ?? false)) return false;
    final node = (this as TFocusStateMixin).focusNode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && isPopupShowing && !node.hasFocus) node.requestFocus();
    });
    return true;
  }

  @override
  void dispose() {
    _opening?.cancel();
    super.dispose();
  }

  /// Toggles popup visibility.
  void togglePopup(BuildContext context) {
    isPopupShowing ? hidePopup() : showPopup(context);
  }

  /// Forces a rebuild of the popup if it is open.
  void rebuildPopup() {
    if (!mounted || !isPopupShowing) return;
    setState(() {});
  }

  /// Wraps the child widget with an [OverlayPortal] anchored to the trigger.
  ///
  /// Call this instead of the old [buildWithDropdownTarget].  The returned
  /// widget is the trigger itself; the overlay child is built lazily via
  /// [overlayChildLayoutBuilder] and positioned without any
  /// [CompositedTransformTarget] / [CompositedTransformFollower].
  Widget buildWithDropdownTarget({required Widget child}) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _overlayController,
      overlayChildBuilder: (ctx, layoutInfo) {
        final rawMaxWidth = contentMaxWidth ?? layoutInfo.childSize.width;
        final effectiveMaxWidth = math.max(contentMinWidth, rawMaxWidth);
        final effectiveMaxHeight = contentMaxHeight != null ? math.max(contentMinHeight, contentMaxHeight!) : double.infinity;

        final constraints = TPopupConstraints.calculate(
          context,
          targetSize: layoutInfo.childSize,
          transform: layoutInfo.childPaintTransform,
          inputConstraints: BoxConstraints(
            minWidth: contentMinWidth,
            minHeight: contentMinHeight,
            maxWidth: effectiveMaxWidth,
            maxHeight: effectiveMaxHeight,
          ),
          popupAlignment: _widget.popupAlignment,
          defaultSize: _defaultSize,
        );

        return shouldCenteredOverlay ? buildCenteredOverlayChild(context, constraints) : buildAnchoredOverlayChild(context, constraints);
      },
      child: KeyedSubtree(key: _dropdownTargetKey, child: child),
    );
  }

  Widget buildCenteredOverlayChild(BuildContext context, TPopupConstraints constraints) {
    return Stack(
      children: [
        if (!persistent)
          Positioned.fill(
            child: GestureDetector(
              excludeFromSemantics: true,
              onTap: hidePopup,
              child: Container(color: Theme.of(context).dialogTheme.barrierColor),
            ),
          ),
        Align(
          alignment: constraints.contentAlignment,
          child: ConstrainedBox(
            constraints: constraints.contentBox,
            child: buildContentWidget(context),
          ),
        ),
      ],
    );
  }

  Widget buildAnchoredOverlayChild(BuildContext context, TPopupConstraints constraints) {
    return Stack(
      children: [
        if (!persistent)
          Positioned.fill(
            child: GestureDetector(excludeFromSemantics: true, onTap: hidePopup, child: Container(color: Colors.transparent)),
          ),
        CustomSingleChildLayout(
          delegate: PopupPositionDelegate(
            constraints: constraints,
            alignment: _widget.popupAlignment,
            offset: _widget.offset,
          ),
          child: ConstrainedBox(
            constraints: constraints.contentBox,
            child: buildContentWidget(context),
          ),
        ),
      ],
    );
  }

  Widget buildContentWidget(BuildContext context) {
    final colors = context.colors;
    // Opaque to pointer events in the semantics tree, as Material's dialogs are. On the web (semantics on) a click goes to the topmost
    // semantics element that takes pointer events; a part of the popup without a node of its own (a clock dial, padding) would otherwise
    // hand the click to a button or field of the page beneath, as that node's tap. Over this opaque, non-tappable node the click reaches
    // the framework as pointer events and lands on the popup.
    return Semantics(
      container: true,
      hitTestBehavior: SemanticsHitTestBehavior.opaque,
      child: _contentCard(context, colors),
    );
  }

  Widget _contentCard(BuildContext context, ColorScheme colors) {
    return TCard(
      elevation: 0,
      // Same outline + two-layer shadow as TMenuOverlayPanel (the TDropdown/TSidebar overlay
      // engine) so every popup card in the library reads as one consistent "floating surface"
      // style: a light, wide ambient shadow for lift, plus a short, tight contact shadow for a
      // crisp edge, both tinted from the theme's shadow color rather than flat black.
      border: BoxBorder.all(color: colors.outlineVariant.withAlpha(60), width: 1),
      shadow: [
        BoxShadow(color: colors.shadow.withAlpha(15), blurRadius: 32.0, spreadRadius: 2.0, offset: const Offset(0, 12)),
        BoxShadow(color: colors.shadow.withAlpha(30), blurRadius: 8.0, spreadRadius: -2.0, offset: const Offset(0, 2)),
      ],
      padding: EdgeInsets.zero,
      margin: EdgeInsets.zero,
      // Matches TMenuOverlayPanel's overlayBorderRadius so the popup card and the
      // dropdown/sidebar overlay card read as the same shape.
      borderRadius: BorderRadius.circular(14),
      child: Container(
        key: _contentKey,
        child: Stack(
          children: [
            getContentWidget(context),
            // Anchored (desktop) popups already dismiss on an outside tap/click, right next to
            // their trigger — an explicit close button there is redundant chrome. Centered
            // (mobile modal) popups keep it since the barrier tap target is easy to miss.
            if (_widget.showCloseButton && effectivePopupMode != TPopupMode.anchored)
              Positioned(top: 0, right: 0, child: TIcon.close(size: 20, padding: EdgeInsets.all(5), onTap: hidePopup)),
          ],
        ),
      ),
    );
  }
}
