import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

part 'table_details.dart';

/// A rich data table with responsive layout.
///
/// `TTable` displays tabular data with:
/// - Responsive design (switches to cards on mobile)
/// - Sortable, filterable columns
/// - Pagination
/// - Selection (single/multiple)
/// - Expandable rows
/// - Editable cells
/// - Async loading
///
/// ## Basic Usage
///
/// ```dart
/// TTable<User, String>(
///   headers: [
///     TTableHeader(text: 'Name', map: (user) => user.name),
///     TTableHeader(text: 'Email', map: (user) => user.email),
///   ],
///   items: users,
/// )
/// ```
///
/// ## Advanced Usage
///
/// ```dart
/// TTable<User, String>(
///   headers: [
///     TTableHeader.image('Avatar', (user) => user.avatarUrl),
///     TTableHeader(text: 'Name', map: (user) => user.name),
///     TTableHeader.actions((user) => [
///       TButton.icon(icon: HugeIcons.strokeRoundedEdit02, onPressed: () => edit(user)),
///     ]),
///   ],
///   controller: listController,
///   customTheme: myTableTheme,
/// )
/// ```
///
/// See also:
/// - [TTableHeader] for column definitions
/// - [TListController] for state management
class TTable<T, K> extends StatefulWidget with TListMixin<T, K> {
  /// Defines the columns of the table.
  final List<TTableHeader<T, K>> headers;

  /// Custom theme for the table.
  final TTableTheme? theme;

  //List
  @override
  final List<T>? items;
  @override
  final int? itemsPerPage;
  @override
  final String? search;
  @override
  final int? searchDelay;
  @override
  final TLoadListener<T>? onLoad;
  @override
  final ItemKeyAccessor<T, K>? itemKey;
  @override
  final TListController<T, K>? controller;
  @override
  final TControllerReadyListener<T, K>? onControllerReady;

  /// Detailed configuration for expansion and item info.
  final TTableDetails<T, K>? details;

  /// Whether specific cells are editable.
  final bool editable;

  /// Whether the first row opens in edit mode (all its cells as inputs) when items first appear.
  ///
  /// Makes it obvious the table is editable, e.g. for generated variants. Requires [editable].
  final bool activateFirstRow;

  /// Optional external notifier for the active (editing) row.
  ///
  /// Use [TTable.rowCellKey] to activate a row: `notifier.value = TTable.rowCellKey(item.key)`.
  /// When omitted the table owns an internal one. Requires [editable].
  final ValueNotifier<String?>? activeCellNotifier;

  /// The [activeCellNotifier] value that puts the row with [itemKey] in edit mode.
  static String rowCellKey(Object? itemKey) => '${itemKey}_';

  /// Whether each row shows a trailing delete icon that removes it from the controller.
  final bool removable;

  /// Whether tapping on a row expands its details.
  /// If not specified, defaults to [details.expandOnRowTap] (which defaults to true).
  final bool? expandOnRowTap;

  /// Alias for [expandOnRowTap].
  final bool? rowTapDetails;

  /// Alias for [expandOnRowTap].
  final bool? onRowTapDetails;

  /// Whether text within the table and its details views is selectable. Defaults to true.
  final bool selectableText;

  // Theme overrides

  /// Grid layout mode.
  final TGridMode? grid;

  /// Delegate for controlling grid layout.
  final TGridDelegateBuilder? gridDelegate;

  /// Whether the table should shrink-wrap its content.
  final bool? shrinkWrap;

  /// Custom header widget.
  final TListHeaderBuilder? headerBuilder;

  /// Custom footer widget.
  final TListFooterBuilder? footerBuilder;

  /// Whether to enable infinite scroll.
  final bool? infiniteScroll;

  /// Whether the header should be sticky.
  final bool? headerSticky;

  /// Whether the footer should be sticky.
  final bool? footerSticky;

  /// Whether to use dense layout (less padding).
  final bool? dense;

  /// Custom builder for the row.
  ///
  /// If provided, this builder is called for each row and can be used to
  /// wrap or replace the default row card.
  final Widget Function(BuildContext ctx, TListItem<T, K> item, int index, Widget row)? rowBuilder;

  /// Builder for content before the list items.
  final WidgetBuilder? beforeItemsBuilder;

  /// Returns a remembered measurement for the given layout and width, used for the first page-size estimate.
  final TItemHeightSample? Function(bool isCardView, bool dense, double width)? rowHeightHint;

  /// Reports the measured item height and chrome of a layout at a width so they can be remembered and returned from [rowHeightHint].
  final void Function(bool isCardView, bool dense, double width, double item, double chrome)? onRowHeightMeasured;

  /// Custom builder for the row background color.
  final Color? Function(TListItem<T, K> item, int index)? rowColorBuilder;

  /// Optional builder for a status bar on the row's leading edge (e.g. red for out of stock): a clearer status mark
  /// than [rowColorBuilder]'s full tint, which reads like a selected row.
  final Color? Function(TListItem<T, K> item, int index)? rowAccentBuilder;

  /// Overrides the card rendered in card view (small screens / card / grid modes).
  ///
  /// [onTap] opens the item's details when the table is expandable, otherwise null.
  final Widget Function(BuildContext ctx, TListItem<T, K> item, int index, VoidCallback? onTap)? mobileCardBuilder;

  /// Custom builder to retrieve a validation error for a given row and column.
  final String? Function(T data, String column)? cellErrorBuilder;

  /// Optional static map of cell errors.
  final Map<String, String>? cellErrors;

  /// Optional notifier for dynamic cell errors.
  final ValueNotifier<Map<String, String>>? cellErrorsNotifier;

  /// Creates a data table.
  const TTable({
    super.key,
    required this.headers,
    this.theme,
    //List
    this.items,
    this.itemsPerPage,
    this.search,
    this.searchDelay,
    this.onLoad,
    this.itemKey,
    this.controller,
    this.onControllerReady,
    //Details
    this.details,
    this.editable = false,
    this.activateFirstRow = false,
    this.activeCellNotifier,
    this.removable = false,
    this.cellErrorBuilder,
    this.cellErrors,
    this.cellErrorsNotifier,
    this.expandOnRowTap,
    this.rowTapDetails,
    this.onRowTapDetails,
    this.selectableText = true,
    // Theme overrides
    this.grid,
    this.gridDelegate,
    this.shrinkWrap,
    this.headerBuilder,
    this.footerBuilder,
    this.infiniteScroll,
    this.headerSticky,
    this.footerSticky,
    this.dense,
    this.rowBuilder,
    this.rowColorBuilder,
    this.rowAccentBuilder,
    this.mobileCardBuilder,
    this.beforeItemsBuilder,
    this.rowHeightHint,
    this.onRowHeightMeasured,
  }) : assert(
          theme == null ||
              (grid == null &&
                  gridDelegate == null &&
                  shrinkWrap == null &&
                  headerBuilder == null &&
                  footerBuilder == null &&
                  infiniteScroll == null &&
                  headerSticky == null &&
                  footerSticky == null &&
                  dense == null),
          'Cannot provide both theme and individual theme properties.',
        );

  @override
  State<TTable<T, K>> createState() => _TTableState<T, K>();
}

class _TTableState<T, K> extends State<TTable<T, K>> with TListStateMixin<T, K, TTable<T, K>> {
  TTableTheme? _cachedTheme;
  TTable<T, K>? _cachedThemeForWidget;

  TTableTheme get wTheme {
    if (_cachedTheme != null && _cachedThemeForWidget == widget) {
      return _cachedTheme!;
    }
    final resolved = _resolveTheme();
    _cachedTheme = resolved;
    _cachedThemeForWidget = widget;
    return resolved;
  }

  List<TTableHeader<T, K>> get _effectiveHeaders {
    final order = listController.headerOrder;
    final visibility = listController.headerVisibility;
    if (order.isEmpty) {
      return widget.headers.where((h) => visibility[h.text] ?? true).toList();
    }

    final orderedVisibleHeaders = <TTableHeader<T, K>>[];
    for (final text in order) {
      if (visibility[text] ?? true) {
        final index = widget.headers.indexWhere((h) => h.text == text);
        if (index != -1) {
          orderedVisibleHeaders.add(widget.headers[index]);
        }
      }
    }
    // Also include any headers that are not in headerOrder (e.g. actions column)
    for (final h in widget.headers) {
      if (!order.contains(h.text)) {
        if (visibility[h.text] ?? true) {
          orderedVisibleHeaders.add(h);
        }
      }
    }
    return orderedVisibleHeaders;
  }

  bool _headersEquals(List<TTableHeader<T, K>> a, List<TTableHeader<T, K>> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].text != b[i].text) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Column-width memoisation
  // ---------------------------------------------------------------------------

  /// Cached column measurements — the expensive step (text layout over a
  /// data sample). Only recomputed when headers, selection/expansion mode,
  /// tree depth, or the underlying data actually change. Turning this into
  /// either the required-width threshold or final per-column pixel widths
  /// for a given width is then pure arithmetic — see
  /// [TTableColumnMeasurements.resolve] — so resizing doesn't re-measure text.
  TTableColumnMeasurements? _cachedMeasurements;
  List<TTableHeader<T, K>>? _cachedMeasurementsForHeaders;
  bool? _cachedMeasurementsRemovable;
  bool? _cachedMeasurementsReorderable;
  bool? _cachedMeasurementsSelectable;
  bool? _cachedMeasurementsExpandable;
  int? _cachedMeasurementsMaxLevel;
  double? _cachedMeasurementsIndent;
  bool? _cachedMeasurementsIsHierarchical;
  List<TListItem<T, K>>? _cachedMeasurementsForItems;

  int _getMaxTreeLevel() {
    int maxLevel = 0;
    for (final item in listController.value.displayItems) {
      if (item.level > maxLevel) maxLevel = item.level;
    }
    return maxLevel;
  }

  bool _itemsEquals(List<TListItem<T, K>>? a, List<TListItem<T, K>>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return false;
    if (a.length != b.length) return false;
    final sampleCount = math.min(a.length, 50);
    for (int i = 0; i < sampleCount; i++) {
      if (a[i].key != b[i].key || a[i].data != b[i].data) return false;
    }
    return true;
  }

  double get _treeIndent => TTreeCard.indentOf(context);

  TTableColumnMeasurements _getMeasurements() {
    final headers = _effectiveHeaders;
    final selectable = listController.selectable;
    final reorderable = listController.reorderable;
    final removable = widget.removable;
    final expandable = listController.expandable && _showExpandIcon;
    final maxLevel = _getMaxTreeLevel();
    final isHierarchical = listController.isHierarchical;
    final displayItems = listController.value.displayItems;

    if (_cachedMeasurements != null &&
        _cachedMeasurementsForHeaders != null &&
        _headersEquals(_cachedMeasurementsForHeaders!, headers) &&
        _cachedMeasurementsSelectable == selectable &&
        _cachedMeasurementsReorderable == reorderable &&
        _cachedMeasurementsRemovable == removable &&
        _cachedMeasurementsExpandable == expandable &&
        _cachedMeasurementsMaxLevel == maxLevel &&
        _cachedMeasurementsIndent == _treeIndent &&
        _cachedMeasurementsIsHierarchical == isHierarchical &&
        _itemsEquals(_cachedMeasurementsForItems, displayItems)) {
      return _cachedMeasurements!;
    }

    final sampleItems = displayItems.take(50).map((e) => e.data).toList();
    final measurements = TTableTheme.measureColumns<T, K>(
      headers,
      selectable,
      expandable,
      maxTreeLevel: maxLevel,
      isHierarchical: isHierarchical,
      reorderable: reorderable,
      removable: removable,
      sampleItems: sampleItems,
      headerTextStyle: wTheme.headerTheme.textStyle,
      contentTextStyle: wTheme.rowCardTheme.contentTextStyle,
      // The first column holds the tree indent: one TTreeCard level + the chevron slot.
      treeIndentPerLevel: _nestRowTree ? _treeIndent : 16.0,
      treeBaseWidth: _nestRowTree ? TTreeCard.chevronWidth : 36.0,
    );

    _cachedMeasurements = measurements;
    _cachedMeasurementsForHeaders = headers;
    _cachedMeasurementsSelectable = selectable;
    _cachedMeasurementsReorderable = reorderable;
    _cachedMeasurementsRemovable = removable;
    _cachedMeasurementsExpandable = expandable;
    _cachedMeasurementsMaxLevel = maxLevel;
    _cachedMeasurementsIndent = _treeIndent;
    _cachedMeasurementsIsHierarchical = isHierarchical;
    _cachedMeasurementsForItems = List<TListItem<T, K>>.of(displayItems);
    return measurements;
  }

  double _getRequiredWidth() => _getMeasurements().requiredWidth;

  Map<int, TableColumnWidth> _getColumnWidths(double availableWidth) => _getMeasurements().resolve(availableWidth);

  TTableTheme _resolveTheme() {
    TTableTheme theme = widget.theme ?? context.theme.tableTheme;

    theme = theme.copyWith(
      dragHandle: TListDragHandle.builder,
      grid: widget.grid,
      gridDelegate: widget.gridDelegate,
      shrinkWrap: widget.shrinkWrap,
      headerBuilder: widget.headerBuilder,
      footerBuilder: widget.footerBuilder,
      infiniteScroll: widget.infiniteScroll,
      headerSticky: widget.headerSticky,
      footerSticky: widget.footerSticky,
      dense: widget.dense,
    );

    if (theme.dense == true) {
      theme = theme.copyWith(
        headerTheme: theme.headerTheme.copyWith(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
        rowCardTheme: theme.rowCardTheme.copyWith(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          margin: const EdgeInsets.symmetric(vertical: 1),
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
        mobileCardTheme: theme.mobileCardTheme.copyWith(
          padding: const EdgeInsets.all(4),
          margin: const EdgeInsets.only(bottom: 2),
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          vSpacing: 4,
          hSpacing: 8,
          gap: 2,
        ),
      );
    }

    // Vertical spacing between items is rendered by the list separator, not by card margins.
    final rowMargin = theme.rowCardTheme.margin;
    final cardMargin = theme.mobileCardTheme.margin;
    _rowGap = rowMargin.top + rowMargin.bottom;
    _cardGap = cardMargin.top + cardMargin.bottom;
    return theme.copyWith(
      rowCardTheme: theme.rowCardTheme.copyWith(margin: rowMargin.copyWith(top: 0, bottom: 0)),
      mobileCardTheme: theme.mobileCardTheme.copyWith(margin: cardMargin.copyWith(top: 0, bottom: 0)),
    );
  }

  double _rowGap = 0;
  double _cardGap = 0;

  late final ValueNotifier<String?>? _activeCellNotifier;
  bool _ownsActiveCellNotifier = false;
  bool _firstRowActivated = false;

  void _activateFirstRowIfNeeded() {
    if (!widget.activateFirstRow || _firstRowActivated || _activeCellNotifier == null) return;
    final items = listController.value.displayItems;
    if (items.isEmpty) return;
    _firstRowActivated = true;
    final key = TTable.rowCellKey(items.first.key);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _activeCellNotifier.value = key;
    });
  }

  @override
  TListController<T, K> buildController() {
    final hasBuilder = widget.details?.builder != null || widget.details?.createBuilder != null;
    return TListController<T, K>(
      items: widget.items ?? [],
      itemsPerPage: widget.itemsPerPage ?? 0,
      search: widget.search ?? '',
      searchDelay: widget.searchDelay,
      onLoad: widget.onLoad,
      itemKey: widget.itemKey,
      expansionMode: hasBuilder ? TExpansionMode.single : TExpansionMode.none,
      autoExpandFirst: widget.details?.autoExpandFirst ?? false,
      autoSelectFirst: widget.details?.autoSelectFirst ?? false,
    );
  }

  @override
  void initState() {
    super.initState();
    _ownsActiveCellNotifier = widget.editable && widget.activeCellNotifier == null;
    _activeCellNotifier = widget.editable ? (widget.activeCellNotifier ?? ValueNotifier<String?>(null)) : null;
    _validateExpansionMode();
    _activateFirstRowIfNeeded();
  }

  @override
  void didUpdateWidget(covariant TTable<T, K> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _cachedTheme = null;
    if (oldWidget.headers != widget.headers || oldWidget.controller != widget.controller) {
      _cachedMeasurements = null;
    }
    // items/search/itemsPerPage sync is handled automatically by TListStateMixin.didUpdateWidget.
    // Handle table-details-specific updates (expansion mode changes, overlay dismissal).
    _handleDetailsDidUpdateWidget(oldWidget);
  }

  void refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    // A dialog or side sheet opened by this table lives on the root navigator, so it would outlive the page the table is on
    final open = _currentTarget;
    final navigator = _overlayNavigator;
    if (open != null && navigator != null && _isOverlayMode(open.mode) && open.mode != TTableExpansionMode.page) {
      WidgetsBinding.instance.addPostFrameCallback((_) => navigator.maybePop(_kTransitionResult));
    }
    // A full-page detail is pushed on the enclosing navigator, which outlives this table when the user
    // navigates elsewhere (e.g. sidebar). Remove it, otherwise it lingers as a greyed, blocking route.
    final pageRoute = _pageRoute;
    final pageNavigator = _pageNavigator;
    if (pageRoute != null && pageNavigator != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (pageNavigator.mounted && pageRoute.isActive) pageNavigator.removeRoute(pageRoute);
      });
    }
    if (_ownsActiveCellNotifier) _activeCellNotifier?.dispose();
    super.dispose();
  }

  _ActiveDetailTarget<K>? _currentTarget;

  /// True while this table is deactivated (being removed); a lingering page route must not build from its context.
  bool _tableInactive = false;

  @override
  void deactivate() {
    _tableInactive = true;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _tableInactive = false;
  }

  /// The full-page detail route (and its navigator) while one is open, so it can be removed if the table is disposed.
  Route<Object?>? _pageRoute;
  NavigatorState? _pageNavigator;

  /// The root navigator holding the overlay this table presented, kept so the overlay can be closed once the table is gone.
  NavigatorState? _overlayNavigator;

  @override
  void onListStateChanged() {
    super.onListStateChanged();
    _activateFirstRowIfNeeded();
    _syncDetailFlow();
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    _cachedTheme = null;
    final colors = context.colors;

    Widget content = LayoutBuilder(
      builder: (context, constraints) {
        if (effectiveExpansionMode == TTableExpansionMode.side) {
          final hasBuilder = widget.details?.builder != null || widget.details?.createBuilder != null;
          if ((listController.value.activeKey != null || listController.value.isCreatingItem || listController.value.isEditingItem) &&
              hasBuilder) {
            return _buildSideLayout(colors, constraints);
          }
        }

        // Only compute requiredWidth here (inside LayoutBuilder) so we have
        // access to constraints.maxWidth for cache invalidation.
        final requiredWidth = _getRequiredWidth();
        final shouldShowCardView = wTheme.forceCardStyle == true || wTheme.grid != null || constraints.maxWidth < requiredWidth;
        final view = shouldShowCardView ? _buildCardView(colors, constraints) : _buildTableView(colors, constraints);
        return TTableScope(
          controller: listController,
          theme: wTheme,
          dense: wTheme.dense ?? false,
          isCardView: shouldShowCardView,
          expansionMode: effectiveExpansionMode,
          onWillCollapse: widget.details?.onWillCollapse != null ? (dynamic key) => widget.details!.onWillCollapse!(key as K) : null,
          child: view,
        );
      },
    );

    Widget scopedContent = TTableScope(
      controller: listController,
      theme: wTheme,
      dense: wTheme.dense ?? false,
      isCardView: false,
      expansionMode: effectiveExpansionMode,
      onWillCollapse: widget.details?.onWillCollapse != null ? (dynamic key) => widget.details!.onWillCollapse!(key as K) : null,
      child: content,
    );

    // Wrap with TTableCellScope only when editable or when cell errors are present
    // so that cell-activation and cell-error rebuilds are bounded to subscribing cells only.
    if (_activeCellNotifier != null || widget.cellErrorBuilder != null || widget.cellErrors != null || widget.cellErrorsNotifier != null) {
      scopedContent = TTableCellScope(
        activeCellNotifier: _activeCellNotifier ?? ValueNotifier<String?>(null),
        cellErrorBuilder: widget.cellErrorBuilder != null ? (dynamic data, String col) => widget.cellErrorBuilder!(data as T, col) : null,
        cellErrors: widget.cellErrors,
        errorsNotifier: widget.cellErrorsNotifier,
        child: scopedContent,
      );
    }

    if (widget.selectableText) {
      scopedContent = SelectionArea(
        child: scopedContent,
      );
    }

    return scopedContent;
  }

  Widget _buildListScaffold({
    required Widget Function(BuildContext ctx) headerContent,
    required Widget Function(BuildContext ctx, TListItem<T, K> item, int index) itemBuilder,
    required double gap,
    bool nestDescendants = false,
    required bool isCardView,
  }) {
    // Descendants are drawn inside their root's TTreeCard, so they take no separator gap.
    Widget separator(BuildContext ctx, int index) {
      final display = listController.value.displayItems;
      if (nestDescendants && index + 1 < display.length && display[index + 1].level > 0) return const SizedBox.shrink();
      return SizedBox(height: gap);
    }

    return TList<T, K>(
      estimatedItemHeight: isCardView ? null : _estimatedRowHeight(),
      itemHeightHint: (w) => widget.rowHeightHint?.call(isCardView, wTheme.dense ?? false, w),
      onItemHeightMeasured: (w, item, chrome) => widget.onRowHeightMeasured?.call(isCardView, wTheme.dense ?? false, w, item, chrome),
      theme: wTheme.copyWith(
        listSeparatorBuilder: wTheme.listSeparatorBuilder ?? (gap > 0 ? separator : null),
        // First load: placeholder rows shaped like this table (its column count), or cards in card view.
        skeletonBuilder: wTheme.skeletonBuilder ?? (_) => _buildSkeleton(isCardView),
        headerBuilder: (ctx) => _wrapWithFocusDimmer(ctx, headerContent(ctx)),
        footerBuilder: wTheme.footerBuilder == null ? null : (ctx) => _wrapWithFocusDimmer(ctx, wTheme.footerBuilder!(ctx)),
      ),
      beforeItemsBuilder: _buildCreateFormBeforeItems,
      controller: listController,
      itemBuilder: (ctx, item, index) {
        final row = itemBuilder(ctx, item, index);
        Widget finalRow = widget.rowBuilder?.call(ctx, item, index, row) ?? row;
        if (useExpansionFocus || shouldDimOthers) {
          finalRow = _buildFocusRowWrapper(item.key, finalRow, _isInlineExpanded(item));
        }
        return finalRow;
      },
    );
  }

  Widget _buildSkeleton(bool isCardView) {
    if (isCardView) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 4; i++) Padding(padding: EdgeInsets.only(bottom: _rowGap + 8), child: TSkeleton.card(lines: 2)),
        ],
      );
    }
    final columns = _effectiveHeaders.length.clamp(2, 8);
    return TSkeleton.table(rows: 8, columns: columns, hasHeader: false, rowHeight: _estimatedRowHeight());
  }

  /// Row height guessed from the column types before any row is rendered: plain text, chips and switches keep the
  /// base height, while image / multi-value columns raise it by their estimated content height.
  double _estimatedRowHeight() {
    final dense = wTheme.dense ?? false;
    double content = 24;
    for (final h in _effectiveHeaders) {
      final e = h.estimatedHeight;
      if (e != null && e > content) content = e;
    }
    if (dense) content *= 0.85;
    return content + wTheme.rowCardTheme.padding.vertical + _rowGap + 2;
  }

  Widget _buildTableView(ColorScheme colors, BoxConstraints constraints) {
    final columnWidths = _getColumnWidths(constraints.maxWidth);

    return _buildListScaffold(
      gap: _rowGap,
      isCardView: false,
      nestDescendants: _nestRowTree,
      headerContent: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wTheme.headerBuilder != null) wTheme.headerBuilder!(ctx),
          TTableRowHeader<T, K>(
              theme: wTheme.headerTheme,
              headers: widget.headers,
              controller: listController,
              columnWidths: columnWidths,
              showExpandIcon: _showExpandIcon,
              removable: widget.removable),
        ],
      ),
      itemBuilder: (ctx, item, index) {
        if (!_nestRowTree) return _buildRowCard(columnWidths, ctx, item, index);
        return item.level > 0 ? const SizedBox.shrink() : _buildRowTree(ctx, item, index, constraints.maxWidth);
      },
    );
  }

  Widget _buildCardView(ColorScheme colors, BoxConstraints constraints) {
    return _buildListScaffold(
      gap: _cardGap,
      isCardView: true,
      nestDescendants: _nestMobileTree,
      headerContent: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [if (wTheme.headerBuilder != null) wTheme.headerBuilder!(ctx)],
      ),
      itemBuilder: (ctx, item, index) => _buildMobileCard(ctx, item, index),
    );
  }

  Widget _buildCreateFormBeforeItems(BuildContext ctx) {
    final isCreating = listController.value.isCreatingItem;
    final hasCreateBuilder = widget.details?.createBuilder != null;
    if (isCreating && effectiveExpansionMode == TTableExpansionMode.bottom && hasCreateBuilder) {
      final content = widget.details!.createBuilder!(ctx, null, null);
      final wrappedContent = getLayoutWrapper(ctx, widget.details!, true, false, null, content);

      Widget finalContent = wrappedContent;
      if (useExpansionFocus || shouldDimOthers) {
        finalContent = TScrollTop(
          key: const ValueKey('focus_create_form'),
          child: wrappedContent,
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.beforeItemsBuilder != null) widget.beforeItemsBuilder!(ctx),
          finalContent,
          const SizedBox(height: 12),
        ],
      );
    }
    return widget.beforeItemsBuilder?.call(ctx) ?? const SizedBox.shrink();
  }

  bool get shouldDimOthers =>
      (useExpansionFocus && listController.value.expandedDetailKey != null) ||
      (effectiveExpansionMode == TTableExpansionMode.bottom && listController.value.isCreatingItem);

  Widget _wrapWithFocusDimmer(BuildContext context, Widget child) {
    if (!useExpansionFocus && !shouldDimOthers) return child;
    return ListenableBuilder(
      listenable: listController,
      builder: (ctx, childWidget) {
        return TScrollTop.activeOrOpacity(
          child: childWidget!,
          active: false,
          anyActive: shouldDimOthers,
          opacity: widget.details?.dimmedOpacity ?? 0.4,
        );
      },
      child: child,
    );
  }

  Widget _buildFocusRowWrapper(dynamic key, Widget child, bool active) {
    return ListenableBuilder(
      listenable: listController,
      builder: (ctx, rowChild) {
        return TScrollTop.activeOrOpacity(
          child: rowChild!,
          active: active,
          anyActive: shouldDimOthers,
          opacity: widget.details?.dimmedOpacity ?? 0.4,
          key: ValueKey('focus_$key'),
        );
      },
      child: child,
    );
  }

  Future<void> _handleExpansionTap(K key, bool expanding) async {
    if (expanding) {
      if (widget.details?.onWillExpand != null) {
        final allowed = await widget.details!.onWillExpand!(key);
        if (!allowed) return;
      }

      listController.expandDetail(key);
    } else {
      if (widget.details?.onWillCollapse != null) {
        final allowed = await widget.details!.onWillCollapse!(key);
        if (!allowed) return;
      }

      listController.collapseDetail();
    }
  }

  /// True if [item] should render its expanded/edit content inline (bottom mode),
  /// covering both plain expansion and an active edit-in-place.
  bool _isInlineExpanded(TListItem<T, K> item) {
    final target = _computeDesiredTarget();
    final isEditingThisInline = target?.kind == _DetailKind.edit && target?.mode == TTableExpansionMode.bottom && target?.key == item.key;
    final isExpandedContent = listController.value.expandedDetailKey == item.key;
    return isExpandedContent || isEditingThisInline;
  }

  Widget? _resolveExpandedContent(BuildContext ctx, TListItem<T, K> item, int index) {
    final target = _computeDesiredTarget();
    final mode = widget.details?.mode ?? TTableExpansionMode.bottom;
    final details = widget.details;

    final isEditingThisInline = target?.kind == _DetailKind.edit && target?.mode == TTableExpansionMode.bottom && target?.key == item.key;
    if (isEditingThisInline) {
      final content = details?.createBuilder?.call(ctx, item, index);
      if (content == null || details == null) return null;
      return TTableDetailsScope(
        mode: TTableExpansionMode.bottom,
        isEditing: true,
        child: getLayoutWrapper(ctx, details, false, true, item.data, content),
      );
    }
    if (listController.value.expandedDetailKey == item.key && mode == TTableExpansionMode.bottom) {
      final content = details?.builder?.call(ctx, item, index) ?? wTheme.buildDefaultExpandedContent(ctx.colors, item.data, index);
      if (details == null) {
        return TTableDetailsScope(
          mode: TTableExpansionMode.bottom,
          child: content,
        );
      }
      return TTableDetailsScope(
        mode: TTableExpansionMode.bottom,
        child: getLayoutWrapper(ctx, details, false, false, item.data, content),
      );
    }
    return null;
  }

  bool get _showExpandIcon => widget.details?.showExpandIcon ?? true;

  bool get _expandOnRowTap =>
      widget.expandOnRowTap ??
      widget.rowTapDetails ??
      widget.onRowTapDetails ??
      widget.details?.expandOnRowTap ??
      widget.details?.rowTapDetails ??
      true;

  TTableRowCard<T, K> _buildRowCard(Map<int, TableColumnWidth> columnWidths, BuildContext ctx, TListItem<T, K> item, int index) {
    final onRowTap = (listController.expandable && _expandOnRowTap)
        ? () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key)
        : null;

    return TTableRowCard<T, K>(
      index: index,
      item: item,
      headers: _effectiveHeaders,
      theme: wTheme.rowCardTheme,
      width: wTheme.cardWidth,
      columnWidths: columnWidths,
      expandable: listController.expandable,
      showExpandIcon: _showExpandIcon,
      isExpanded: listController.isExpanded(item.key),
      isDetailExpanded: _isInlineExpanded(item),
      expansionMode: effectiveExpansionMode,
      expandSide: effectiveExpansionMode == TTableExpansionMode.side,
      onExpansionChanged: () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key),
      expandedContent: _resolveExpandedContent(ctx, item, index),
      selectable: listController.selectable,
      isSelected: listController.isSelected(item.key),
      onSelectionChanged: () => listController.toggleSelection(item.key),
      onRemove: widget.removable ? () => listController.removeItemByKey(item.key) : null,
      onTap: onRowTap,
      expandIcon: widget.details?.expandIcon,
      collapseIcon: widget.details?.collapseIcon,
      backgroundColor: widget.rowColorBuilder?.call(item, index),
      accentColor: widget.rowAccentBuilder?.call(item, index),
    );
  }

  /// Hierarchical lists on the mobile card view render as nested [TTreeCard]s
  /// (unless a custom [mobileCardBuilder] is supplied).
  bool get _nestRowTree => listController.isHierarchical;

  bool get _nestMobileTree => listController.isHierarchical && widget.mobileCardBuilder == null;

  Widget _buildMobileTree(BuildContext ctx, TListItem<T, K> item, int index) => _buildTree(
        ctx,
        item,
        index,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        header: (expanded, onRowTap) => TTableMobileCard<T, K>(
          index: index,
          item: item,
          headers: _effectiveHeaders,
          theme: wTheme.mobileCardTheme,
          width: wTheme.cardWidth,
          bare: true,
          expandable: listController.expandable,
          showExpandIcon: _showExpandIcon,
          isExpanded: expanded,
          isDetailExpanded: _isInlineExpanded(item),
          expansionMode: effectiveExpansionMode,
          expandSide: effectiveExpansionMode == TTableExpansionMode.side,
          onExpansionChanged: () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key),
          expandedContent: _resolveExpandedContent(ctx, item, index),
          selectable: listController.selectable,
          isSelected: listController.isSelected(item.key),
          onSelectionChanged: () => listController.toggleSelection(item.key),
          onRemove: widget.removable ? () => listController.removeItemByKey(item.key) : null,
          expandIcon: widget.details?.expandIcon,
          collapseIcon: widget.details?.collapseIcon,
        ),
        childBuilder: _buildMobileTree,
      );

  /// Large-screen row cards render hierarchical lists as nested [TTreeCard]s whose headers
  /// are the table rows. A nested card is narrower than the table by its tree indent, so the
  /// columns are resolved for the full table width (identical to the header) and only the first
  /// column gives up that indent. Every other column keeps its exact width and stays straight.
  Widget _buildRowTree(BuildContext ctx, TListItem<T, K> item, int index, double maxWidth, {int depth = 0}) {
    final columnWidths = Map<int, TableColumnWidth>.from(_getColumnWidths(maxWidth));
    final firstDataColumn =
        (listController.reorderable ? 1 : 0) + (listController.selectable ? 1 : 0) + (listController.expandable && _showExpandIcon ? 1 : 0);
    final first = columnWidths[firstDataColumn];
    if (first is FixedColumnWidth) {
      final minFirst = _effectiveHeaders.first.minWidth ?? 50;
      final indent = depth * _treeIndent + TTreeCard.chevronWidth;
      columnWidths[firstDataColumn] = FixedColumnWidth((first.value - indent).clamp(minFirst, double.infinity));
    }
    final rowTheme = wTheme.rowCardTheme;
    final selected = listController.isSelected(item.key);
    return _buildTree(
      ctx,
      item,
      index,
      padding: rowTheme.padding,
      alignLeaves: true,
      // Children sit as far apart as the root cards, not at the tree card's roomier default.
      gap: _rowGap > 0 ? _rowGap : 4,
      background: rowTheme.backgroundColor.resolve({if (selected) WidgetState.selected}),
      header: (expanded, onRowTap) => TTableRowCard<T, K>(
        index: index,
        item: item,
        headers: _effectiveHeaders,
        theme: rowTheme,
        width: wTheme.cardWidth,
        columnWidths: columnWidths,
        bare: true,
        expandable: listController.expandable,
        showExpandIcon: _showExpandIcon,
        isExpanded: expanded,
        isDetailExpanded: _isInlineExpanded(item),
        expansionMode: effectiveExpansionMode,
        expandSide: effectiveExpansionMode == TTableExpansionMode.side,
        onExpansionChanged: () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key),
        expandedContent: _resolveExpandedContent(ctx, item, index),
        selectable: listController.selectable,
        isSelected: selected,
        onSelectionChanged: () => listController.toggleSelection(item.key),
        onRemove: widget.removable ? () => listController.removeItemByKey(item.key) : null,
        expandIcon: widget.details?.expandIcon,
        collapseIcon: widget.details?.collapseIcon,
      ),
      childBuilder: (c, child, childIndex) => _buildRowTree(c, child, childIndex, maxWidth, depth: depth + 1),
    );
  }

  Widget _buildTree(
    BuildContext ctx,
    TListItem<T, K> item,
    int index, {
    required EdgeInsetsGeometry padding,
    required Widget Function(bool expanded, VoidCallback? onRowTap) header,
    required Widget Function(BuildContext ctx, TListItem<T, K> child, int index) childBuilder,
    bool alignLeaves = false,
    double? gap,
    Color? background,
  }) {
    final expanded = listController.isExpanded(item.key);
    final onRowTap = (listController.expandable && _expandOnRowTap)
        ? () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key)
        : null;
    final display = listController.value.displayItems;
    final children = <Widget>[];
    if (expanded) {
      for (final key in item.childrenKeys ?? const <Never>[]) {
        final child = listController.itemsMap[key];
        if (child == null) continue;
        final childIndex = display.indexWhere((x) => x.key == key);
        children.add(childBuilder(ctx, child, childIndex < 0 ? index : childIndex));
      }
    }

    return TTreeCard(
      key: ValueKey('tree_${item.key}'),
      padding: padding,
      gap: gap,
      backgroundColor: widget.rowColorBuilder?.call(item, index) ?? background,
      alignLeaves: alignLeaves,
      centerChevron: !_isInlineExpanded(item),
      expandable: item.hasChildren,
      isExpanded: expanded,
      onExpansionChanged: (_) => listController.toggleExpansion(item.key),
      onTap: onRowTap,
      header: header(expanded, onRowTap),
      children: children,
    );
  }

  Widget _buildMobileCard(BuildContext ctx, TListItem<T, K> item, int index) {
    if (widget.mobileCardBuilder != null) {
      return widget.mobileCardBuilder!(
        ctx,
        item,
        index,
        listController.expandable ? () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key) : null,
      );
    }
    if (_nestMobileTree) {
      // Roots render the whole subtree; descendants are skipped by the flat list.
      return item.level > 0 ? const SizedBox.shrink() : _buildMobileTree(ctx, item, index);
    }
    final onRowTap = (listController.expandable && _expandOnRowTap)
        ? () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key)
        : null;

    return TTableMobileCard<T, K>(
      index: index,
      item: item,
      headers: _effectiveHeaders,
      theme: wTheme.mobileCardTheme,
      width: wTheme.cardWidth,
      expandable: listController.expandable,
      showExpandIcon: _showExpandIcon,
      isExpanded: listController.isExpanded(item.key),
      isDetailExpanded: _isInlineExpanded(item),
      expansionMode: effectiveExpansionMode,
      expandSide: effectiveExpansionMode == TTableExpansionMode.side,
      onExpansionChanged: () => _handleExpansionTap(item.key, listController.value.expandedDetailKey != item.key),
      expandedContent: _resolveExpandedContent(ctx, item, index),
      selectable: listController.selectable,
      isSelected: listController.isSelected(item.key),
      onSelectionChanged: () => listController.toggleSelection(item.key),
      onRemove: widget.removable ? () => listController.removeItemByKey(item.key) : null,
      onTap: onRowTap,
      expandIcon: widget.details?.expandIcon,
      collapseIcon: widget.details?.collapseIcon,
      backgroundColor: widget.rowColorBuilder?.call(item, index),
      accentColor: widget.rowAccentBuilder?.call(item, index),
    );
  }
}
