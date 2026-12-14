import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// A data table component with pagination, sorting, and expandable rows.
///
/// `TDataTable` provides a full-featured table widget with:
/// - Column headers with sorting
/// - Pagination with page size selection
/// - Server-side data loading
/// - Expandable rows for detailed views
/// - Responsive layout (mobile/desktop)
/// - Infinite scroll on mobile
/// - Sticky headers and footers
///
/// ## Basic Usage
///
/// ```dart
/// TDataTable<User, int>(
///   headers: [
///     TTableHeader(
///       text: 'Name',
///       value: (user) => user.name,
///       sortable: true,
///     ),
///     TTableHeader(
///       text: 'Email',
///       value: (user) => user.email,
///     ),
///     TTableHeader(
///       text: 'Status',
///       value: (user) => user.status,
///     ),
///   ],
///   items: users,
///   itemsPerPage: 10,
/// )
/// ```
///
/// ## With Server-Side Loading
///
/// ```dart
/// TDataTable<Product, int>(
///   headers: productHeaders,
///   itemsPerPage: 25,
///   onLoad: (page, search) async {
///     final response = await api.getProducts(page, search);
///     return (response.items, response.hasMore);
///   },
/// )
/// ```
///
/// ## With Expandable Rows
///
/// ```dart
/// TDataTable<Order, int>(
///   headers: orderHeaders,
///   items: orders,
///   expandedBuilder: (context, item, index) {
///     return OrderDetailsWidget(order: item.data);
///   },
/// )
/// ```
///
/// Type parameters:
/// - [T]: The type of items in the table
/// - [K]: The type of the item key
///
/// See also:
/// - [TTableHeader] for column configuration
/// - [TListController] for programmatic control
/// - [TList] for list-based data display
class TDataTable<T, K> extends StatefulWidget with TListMixin<T, K> {
  /// The column headers for the table.
  final List<TTableHeader<T, K>> headers;

  /// Custom theme for the table.
  final TTableTheme? theme;

  //List

  /// The list of items to display.
  @override
  final List<T>? items;

  /// Number of items to display per page.
  @override
  final int? itemsPerPage;

  /// Initial search query.
  @override
  final String? search;

  /// Debounce delay for search in milliseconds.
  @override
  final int? searchDelay;

  /// Callback for loading items from a server.
  @override
  final TLoadListener<T>? onLoad;

  /// Function to extract a unique key from an item.
  @override
  final ItemKeyAccessor<T, K>? itemKey;

  /// Controller for managing table state.
  @override
  final TListController<T, K>? controller;

  /// Callback fired when the list controller is initialized and ready.
  @override
  final TControllerReadyListener<T, K>? onControllerReady;

  /// Detailed configuration for expansion and item info.
  final TTableDetails<T, K>? details;

  /// Number of pagination buttons to show.
  ///
  /// Defaults to 5.
  final int paginationTotalVisible;

  /// Available options for items per page selection.
  ///
  /// Defaults to [TTableTheme.itemsPerPageOptions], else [5, 10, 15, 25, 50].
  final List<int>? itemsPerPageOptions;

  /// Called when the user picks a page size from the items-per-page dropdown (not on auto-fit changes).
  final ValueChanged<int>? onItemsPerPageChanged;

  // Theme overrides

  /// Whether the pagination bar is optional (only shown if there's more than 1 page or items to load).
  final bool? optionalPaginationBar;

  /// Grid layout mode.
  final TGridMode? grid;

  /// Delegate for controlling grid layout.
  final TGridDelegateBuilder? gridDelegate;

  /// Whether the table should shrink-wrap its content.
  final bool? shrinkWrap;

  /// Custom header builder.
  final TListHeaderBuilder? headerBuilder;

  /// Custom footer builder.
  final TListFooterBuilder? footerBuilder;

  /// Whether to enable infinite scroll.
  final bool? infiniteScroll;

  /// Whether the header should be sticky.
  final bool? headerSticky;

  /// Whether the footer should be sticky.
  final bool? footerSticky;

  /// Whether the table is dense.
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

  /// Overrides the card rendered in card view. See [TTable.mobileCardBuilder].
  final Widget Function(BuildContext ctx, TListItem<T, K> item, int index, VoidCallback? onTap)? mobileCardBuilder;

  /// Whether text within the table is selectable. Defaults to true.
  final bool selectableText;

  /// Whether specific cells are editable. See [TTable.editable].
  final bool editable;

  /// Returns an error message for a cell, or null. See [TTable.cellErrorBuilder].
  final String? Function(T data, String column)? cellErrorBuilder;

  /// Creates a data table component.
  const TDataTable({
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
    this.selectableText = true,
    this.editable = false,
    this.cellErrorBuilder,
    //DataTable
    this.paginationTotalVisible = 5,
    this.itemsPerPageOptions,
    this.onItemsPerPageChanged,
    this.beforeItemsBuilder,
    // Theme overrides
    this.grid,
    this.gridDelegate,
    this.shrinkWrap,
    this.headerBuilder,
    this.footerBuilder,
    this.infiniteScroll,
    this.headerSticky,
    this.footerSticky,
    this.rowBuilder,
    this.rowColorBuilder,
    this.rowAccentBuilder,
    this.mobileCardBuilder,
    this.dense,
    this.optionalPaginationBar,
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
  State<TDataTable<T, K>> createState() => _TDataTableState<T, K>();
}

class _TDataTableState<T, K> extends State<TDataTable<T, K>> with TListStateMixin<T, K, TDataTable<T, K>> {
  TWidgetThemeExtension get theme => context.theme;

  TTableTheme get wTheme {
    if (widget.theme != null) return widget.theme!;

    return context.theme.tableTheme.copyWith(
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
  }

  bool get effectiveOptionalPaginationBar {
    if (widget.optionalPaginationBar != null) return widget.optionalPaginationBar!;
    final isInsideExpandedScope = TTableDetailsScope.maybeOf(context) != null || TTableScope.maybeOf(context) != null;
    if (isInsideExpandedScope) {
      return true;
    }
    return false;
  }

  @override
  void onListStateChanged() {
    super.onListStateChanged();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return LayoutBuilder(builder: (_, constraints) {
      final infiniteScroll = wTheme.shrinkWrap == true ? false : (wTheme.infiniteScroll ?? constraints.isMobile);
      final canHeaderSticky = wTheme.shrinkWrap == true ? false : !constraints.isMobile && constraints.maxHeight > 700;
      final canFooterSticky = wTheme.shrinkWrap == true ? false : !constraints.isMobile && constraints.maxHeight > 750;

      return TTable<T, K>(
        theme: wTheme.copyWith(
          infiniteScroll: infiniteScroll,
          headerSticky: wTheme.headerSticky ?? canHeaderSticky,
          footerSticky: wTheme.footerSticky ?? canFooterSticky,
          footerBuilder: (ctx) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!infiniteScroll) _buildToolbar(colors, constraints),
              if (wTheme.footerBuilder != null) wTheme.footerBuilder!(ctx),
            ],
          ),
        ),
        headers: widget.headers,
        controller: listController,
        details: widget.details,
        rowBuilder: widget.rowBuilder,
        rowColorBuilder: widget.rowColorBuilder,
        rowAccentBuilder: widget.rowAccentBuilder,
        mobileCardBuilder: widget.mobileCardBuilder,
        beforeItemsBuilder: widget.beforeItemsBuilder,
        rowHeightHint: widget.rowHeightHint,
        onRowHeightMeasured: widget.onRowHeightMeasured,
        selectableText: widget.selectableText,
        editable: widget.editable,
        cellErrorBuilder: widget.cellErrorBuilder,
      );
    });
  }

  Widget _buildToolbar(ColorScheme colors, BoxConstraints constraints) {
    if (listController.isEmpty) return SizedBox.shrink();

    if (effectiveOptionalPaginationBar) {
      final isOnlyOnePage = listController.totalPages <= 1;
      final hasNoMoreItems = !listController.hasMoreItems;
      if (isOnlyOnePage && hasNoMoreItems) {
        return SizedBox.shrink();
      }
    }

    Widget toolbar = Padding(
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        child: TAlignedRow(
          wrapperModeThreshold: 1,
          left: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                _buildPaginationInfo(colors, 'Rows per page'),
                _buildItemsPerPage(80),
              ],
            )
          ],
          right: [
            _buildPaginationInfo(colors, listController.paginationInfo),
            _buildPaginationBar(listController.page, listController.totalPages),
          ],
        ));

    final dimmedOpacity = widget.details?.dimmedOpacity;
    if (dimmedOpacity != null) {
      toolbar = Opacity(
        opacity: dimmedOpacity,
        child: IgnorePointer(
          child: toolbar,
        ),
      );
    }
    return toolbar;
  }

  Widget _buildPaginationBar(int page, int totalPages) {
    if (listController.isCursorPagination) return _buildCursorNavigationButtons();

    return TPagination(
      currentPage: page,
      totalPages: totalPages,
      totalVisible: widget.paginationTotalVisible,
      onPageChanged: listController.handlePageChange,
    );
  }

  Widget _buildCursorNavigationButtons() {
    return SizedBox(
      width: 100,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          TButton(
            type: TButtonType.icon,
            size: TButtonSize.md.copyWith(icon: 22),
            icon: HugeIcons.strokeRoundedArrowLeft01,
            onTap: listController.canGoToPreviousPage ? () => listController.goToPreviousPage() : null,
          ),
          TButton(
            type: TButtonType.icon,
            size: TButtonSize.md.copyWith(icon: 22),
            icon: HugeIcons.strokeRoundedArrowRight01,
            onTap: listController.canGoToNextPage ? () => listController.goToNextPage() : null,
          ),
        ],
      ),
    );
  }

  Widget _buildItemsPerPage(double width) {
    return SizedBox(
      width: width,
      child: TSelect<int, int, int>(
        theme: theme.textFieldTheme.copyWith(
          size: TInputSize.xs,
          labelPosition: TLabelPosition.aboveField,
        ),
        cardTheme: theme.listCardTheme.copyWith(showSelectionIndicator: false),
        listTheme: theme.listTheme.copyWith(
          animationBuilder: TListAnimationBuilders.fadeIn,
          animationDuration: Duration(milliseconds: 400),
        ),
        filterable: false,
        value: listController.computedItemsPerPage,
        items: listController
            .computeItemsPerPageOptions(widget.itemsPerPageOptions ?? wTheme.itemsPerPageOptions ?? const [5, 10, 15, 25, 50]),
        onValueChanged: (value) {
          listController.handleItemsPerPageChange(value!);
          widget.onItemsPerPageChanged?.call(value);
        },
      ),
    );
  }

  Widget _buildPaginationInfo(ColorScheme colors, String info) {
    return Text(
      info,
      softWrap: false,
      overflow: TextOverflow.visible,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w300, color: colors.onSurface),
    );
  }
}
