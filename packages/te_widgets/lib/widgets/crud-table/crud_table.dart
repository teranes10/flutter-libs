import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:te_widgets/te_widgets.dart';
import 'package:pdf/widgets.dart' as pw;

part 'crud_table_top_bar.dart';
part 'crud_table_builder.dart';
part 'crud_table_actions.dart';
part 'crud_table_export.dart';
part 'crud_table_form.dart';
part 'crud_table_settings.dart';
part 'crud_table_row_fx.dart';
part 'crud_table_saved_filters.dart';

const double _kMobilePageInset = 12;
const double _kDesktopPageInset = 6;

/// A complete CRUD (Create, Read, Update, Delete) table component.
///
/// `TCrudTable` provides a full-featured data table with:
/// - Create, edit, view, archive, restore, and delete operations
/// - Form-based create/edit dialogs
/// - Active and archive tabs
/// - Permission-based action visibility
/// - Expandable rows
/// - Server-side or client-side data
/// - Custom actions
///
/// ## Basic Usage
///
/// ```dart
/// TCrudTable<Product, int, ProductForm>(
///   headers: productHeaders,
///   items: products,
///   createForm: () => ProductForm(),
///   editForm: (product) => ProductForm.fromProduct(product),
///   onCreate: (form) async {
///     return await api.createProduct(form.toJson());
///   },
///   onEdit: (product, form) async {
///     return await api.updateProduct(product.id, form.toJson());
///   },
///   onArchive: (product) async {
///     await api.archiveProduct(product.id);
///     return true;
///   },
/// )
/// ```
///
/// ## With Archive Support
///
/// ```dart
/// TCrudTable<User, int, UserForm>(
///   headers: userHeaders,
///   onLoad: (options) async {
///     final response = await api.getUsers(options);
///     return TLoadResult(
///        response.users,
///        response.total,
///     );
///   },
///   onArchiveLoad: (options) async {
///     final response = await api.getArchivedUsers(options);
///     return TLoadResult(
///        response.users,
///        response.total,
///     );
///   },
///   onRestore: (user) async {
///     await api.restoreUser(user.id);
///     return true;
///   },
///   onDelete: (user) async {
///     await api.deleteUser(user.id);
///     return true;
///   },
/// )
/// ```
///
/// Type parameters:
/// - [T]: The type of items in the table
/// - [K]: The type of the item key
/// - [F]: The form type (must extend TFormBase)
///
/// - [TFormBase] for form definitions
class TCrudTable<T, K, F extends TFormBase> extends StatefulWidget {
  /// The column headers for the table.
  final List<TTableHeader<T, K>> headers;

  /// The list of active items (for client-side). Null while they are still loading (with neither [onLoad] nor [controller]): the table shows its
  /// full chrome with skeleton rows, and fills in when a list arrives. Each new list replaces the rows in place, keeping search, page and the
  /// open row (live data).
  final List<T>? items;

  /// Callback for loading active items (for server-side).
  final TLoadListener<T>? onLoad;

  /// Called by the top bar's Refresh button, beside the search. A client-side list (one given [items] / [archivedItems]) shows the button only
  /// with this, and the caller re-reads the data and passes the new items in. A server-side list always shows it and re-reads its current tab
  /// itself; this then reloads anything else the page shows with it (e.g. metric totals).
  final VoidCallback? onRefresh;

  /// Function to extract the unique key for an item.
  final ItemKeyAccessor<T, K>? itemKey;

  /// The text a client-side search matches against (default: the item's `toString`).
  final ItemToString<T>? itemToString;

  /// Delay in milliseconds between the last keystroke and the search (default: [TListController]'s, 2500 ms server-side, 750 ms client-side).
  final int? searchDelay;

  /// Server-side lists: a new value re-reads the active and archived tabs from their first page, e.g. a revision bumped after a write elsewhere.
  final Object? refreshKey;

  /// Makes rows draggable. Reports the dragged row and its anchor: the row it now sits right after (moved down) or right before (moved up).
  /// Keys, not indexes, so the move means the same thing when the list is searched, filtered or on a later page: the anchor's position in the
  /// caller's full order is the dragged row's new position. The rows reset from [items] on the next change, so a refused move snaps back.
  final void Function(K movedKey, K anchorKey)? onReorder;

  /// Sizes the table to its rows instead of filling (and scrolling inside) a bounded height, for a table in a page that already scrolls.
  final bool shrinkWrap;

  /// Function to extract the children list for a hierarchical item.
  final List<T>? Function(T item)? itemChildren;

  /// Controller for managing active items.
  final TListController<T, K>? controller;

  /// Callback fired when the active list controller is initialized and ready.
  final TControllerReadyListener<T, K>? onControllerReady;

  /// The list of archived items (for client-side).
  final List<T>? archivedItems;

  /// Callback for loading archived items (for server-side).
  final TLoadListener<T>? onArchiveLoad;

  /// Controller for managing archived items.
  final TListController<T, K>? archiveController;

  /// Callback fired when the archived list controller is initialized and ready.
  final void Function(TListController<T, K> controller)? onArchiveControllerReady;

  /// Factory function to create a new form.
  final F Function()? createForm;

  /// Factory function to create an edit form from an item.
  final F Function(T item)? editForm;

  /// Callback for creating a new item.
  final Future<T?> Function(F form)? onCreate;

  /// Callback for editing an existing item.
  final Future<T?> Function(T item, F form)? onEdit;

  /// Callback for viewing an item.
  final Future<void> Function(T item)? onView;

  /// Callback for archiving an item.
  final Future<bool?> Function(T item)? onArchive;

  /// Callback for restoring an archived item.
  final Future<bool?> Function(T item)? onRestore;

  /// Callback for permanently deleting an item.
  final Future<bool?> Function(T item)? onDelete;

  /// Configuration for the CRUD table.
  final TCrudConfig<T, K> config;

  /// Builder for expanded row content.
  final TListExpandedBuilder<T, K>? expandedBuilder;

  /// Detailed configuration for row expansion. If provided, overrides [expansionMode], [createMode], [expandedBuilder], etc.
  final TTableDetails<T, K>? expandedDetails;

  /// Defines how the expanded content is presented.
  final TTableExpansionMode expansionMode;

  /// Defines how the expanded content is presented during creation/editing.
  final TTableExpansionMode? createMode;

  /// Custom width for the dialog when in dialog mode. Defaults to 800.
  final double? dialogWidth;

  /// Custom width for the dialog when creating or editing items in dialog mode.
  final double? createDialogWidth;

  /// Custom width for the side overlay when in sideOverlay mode. Defaults to 500.
  final double? sideOverlayWidth;

  /// Custom width for the side overlay when creating or editing items in sideOverlay mode.
  final double? createSideOverlayWidth;

  /// Optional minimum width constraint for the side overlay. Defaults to 320.
  final double? sideOverlayMinWidth;

  /// Optional maximum width constraint for the side overlay.
  final double? sideOverlayMaxWidth;

  /// Optional width ratio (fraction of screen width, e.g. 0.5) for responsive side overlay.
  final double? sideOverlayWidthRatio;

  /// Optional minimum width constraint for the side overlay when creating/editing.
  final double? createSideOverlayMinWidth;

  /// Optional maximum width constraint for the side overlay when creating/editing.
  final double? createSideOverlayMaxWidth;

  /// Optional width ratio for the side overlay when creating/editing.
  final double? createSideOverlayWidthRatio;

  /// Function to extract the title from an item.
  final String? Function(T x)? itemTitle;

  /// Function to extract the sub-title from an item.
  final String? Function(T x)? itemSubTitle;

  /// Function to extract the description from an item.
  final String? Function(T x)? itemDescription;

  /// Function to extract the image URL from an item.
  final String? Function(T x)? itemImageUrl;

  /// Function to extract key-value information from an item.
  final List<TKeyValue>? Function(T x)? itemInfo;

  /// Function to extract status/attribute chips shown under the sub-title in the
  /// detail header. Leave the chips' `size` null so they follow the subtitle font size.
  final List<Widget> Function(T x)? itemHighlights;

  /// Whether to display key and value inline in grid layout (Key: Value) for itemInfo. Defaults to true.
  final bool itemInfoGridInline;

  final TTableTheme? theme;

  /// Custom builder for the row.
  ///
  /// If provided, this builder is called for each row and can be used to
  /// wrap or replace the default row card.
  final Widget Function(BuildContext ctx, TListItem<T, K> item, int index, Widget row)? rowBuilder;

  /// Custom builder for the row background color.
  final Color? Function(TListItem<T, K> item, int index)? rowColorBuilder;

  /// Optional builder for a status bar on the row's leading edge (e.g. red for out of stock): a clearer status mark
  /// than [rowColorBuilder]'s full tint, which reads like a selected row.
  final Color? Function(TListItem<T, K> item, int index)? rowAccentBuilder;

  /// Overrides the card shown in card view (small screens, card and grid modes).
  ///
  /// When omitted, a `TTile` card is built from [itemTitle], [itemSubTitle] and
  /// [itemImageUrl]. [onTap] opens the item's details.
  final Widget Function(BuildContext ctx, TListItem<T, K> item, int index, VoidCallback? onTap)? mobileCardBuilder;

  /// Explicit filter field definitions for the table.
  /// If omitted for client-side tables, filter fields are automatically inferred from [headers].
  /// For server-side tables, filters must be explicitly provided.
  final List<TFilterDef<T>>? filters;

  /// Custom header widget rendered at the top of the table (above top bar controls and table content).
  ///
  /// Useful for placing page titles, descriptions, breadcrumbs, and summary KPI metric tiles
  /// without needing an external [SingleChildScrollView].
  final Widget? header;

  /// Custom header builder for building dynamic header content.
  final Widget Function(BuildContext ctx)? headerBuilder;

  /// Optional padding for the table content and scrollable area.
  final EdgeInsets? padding;

  /// Creates a CRUD table.
  const TCrudTable({
    super.key,
    required this.headers,
    this.items,
    this.onLoad,
    this.onRefresh,
    this.itemKey,
    this.itemToString,
    this.searchDelay,
    this.refreshKey,
    this.onReorder,
    this.shrinkWrap = false,
    this.itemChildren,
    this.archivedItems,
    this.onArchiveLoad,
    this.createForm,
    this.editForm,
    this.onCreate,
    this.onView,
    this.onEdit,
    this.onArchive,
    this.onRestore,
    this.onDelete,
    this.config = const TCrudConfig(),
    this.controller,
    this.onControllerReady,
    this.archiveController,
    this.onArchiveControllerReady,
    this.expandedBuilder,
    this.expandedDetails,
    this.expansionMode = TTableExpansionMode.sideOverlay,
    this.createMode = TTableExpansionMode.dialog,
    this.dialogWidth,
    this.createDialogWidth,
    this.sideOverlayWidth,
    this.createSideOverlayWidth,
    this.sideOverlayMinWidth,
    this.sideOverlayMaxWidth,
    this.sideOverlayWidthRatio,
    this.createSideOverlayMinWidth,
    this.createSideOverlayMaxWidth,
    this.createSideOverlayWidthRatio,
    required this.itemTitle,
    this.itemSubTitle,
    this.itemDescription,
    this.itemImageUrl,
    this.itemInfo,
    this.itemHighlights,
    this.itemInfoGridInline = true,
    this.theme,
    this.rowBuilder,
    this.rowColorBuilder,
    this.rowAccentBuilder,
    this.mobileCardBuilder,
    this.filters,
    this.header,
    this.headerBuilder,
    this.padding,
  })  : assert(
          controller == null || (items == null && onLoad == null && onControllerReady == null && itemKey == null && itemChildren == null),
          'Provide either `controller` OR (`items` / `onLoad` / `onControllerReady` / `itemKey`), not both.',
        ),
        assert(
          archiveController == null || (archivedItems == null && onArchiveLoad == null && onArchiveControllerReady == null),
          'Provide either `archiveController` OR (`archivedItems` / `onArchiveLoad` / `onArchiveControllerReady`), not both.',
        );

  @override
  State<TCrudTable<T, K, F>> createState() => _TCrudTableState<T, K, F>();
}

class _TCrudTableState<T, K, F extends TFormBase> extends State<TCrudTable<T, K, F>> {
  late final TListController<T, K> _listController;
  late final TListController<T, K> _archiveListController;

  late final bool _isControllerOwned;
  late final bool _isArchiveControllerOwned;

  int _currentTab = 0;

  /// Selected value of the filter tabs (see [TCrudConfig.tabs]).
  Object? _filterTab;
  final Map<T, Map<String, bool>> _permissionCache = {};

  /// Pending row animations per controller (added / updated / removing), keyed by item key.
  final Map<TListController<T, K>, Map<K, _RowFx>> _rowFx = {};

  /// Bumped whenever [_rowFx] changes so mounted rows pick it up without a table rebuild.
  final ValueNotifier<int> _rowFxTick = ValueNotifier(0);

  bool _hasInitializedRouteSettings = false;
  bool _hasAppliedThemeItemsPerPage = false;

  /// The page size the user picked from the dropdown; persisted per table like the other settings.
  int? _userItemsPerPage;

  /// Puts [size] on an owned controller: before the first load it is set silently (the list's first load uses it),
  /// otherwise the page reloads with it.
  void _applyItemsPerPage(TListController<T, K> c, bool owned, int size) {
    if (!owned || size <= 0) return;
    c.autoItemsPerPage = false;
    if (size == c.itemsPerPage) return;
    if (c.isServerSide && c.isEmpty && !c.isFetching) {
      c.updateState(who: 'applyItemsPerPage', itemsPerPage: size);
    } else {
      c.handleItemsPerPageChange(size);
    }
  }

  void _applyItemsPerPageToBoth(int size) {
    _applyItemsPerPage(_listController, _isControllerOwned, size);
    _applyItemsPerPage(_archiveListController, _isArchiveControllerOwned, size);
  }

  /// The user picked [size] in one list's dropdown: keep the other list in step and remember it for this table.
  void _onUserItemsPerPageChanged(int size) {
    _userItemsPerPage = size;
    _applyItemsPerPageToBoth(size);
    _persistRouteSettings();
  }

  List<String> get _headerOrder => _listController.headerOrder;
  Map<String, bool> get _headerVisibility => _listController.headerVisibility;
  final GlobalKey _dropdownListKey = GlobalKey();
  Offset _lastPointerPosition = Offset.zero;

  void _reconcileHeaders(List<String> restoredOrder, Map<String, bool> restoredVisibility) {
    final widgetHeaderTexts = widget.headers.map((h) => h.text).toList();
    final newOrder = <String>[];
    for (final text in restoredOrder) {
      if (widgetHeaderTexts.contains(text)) {
        newOrder.add(text);
      }
    }
    for (final text in widgetHeaderTexts) {
      if (!newOrder.contains(text)) {
        newOrder.add(text);
      }
    }

    final newVisibility = <String, bool>{};
    for (final text in widgetHeaderTexts) {
      newVisibility[text] = restoredVisibility[text] ?? true;
    }

    _listController.updateColumns(newOrder, newVisibility);
    _archiveListController.updateColumns(newOrder, newVisibility);
  }

  void toggleHeaderVisibility(String text, bool visible) {
    _listController.updateHeaderVisibility(text, visible);
    _archiveListController.updateHeaderVisibility(text, visible);
    _persistRouteSettings();
  }

  void rebuildTable() {
    setState(() {});
  }

  /// Running average of the measured item height per layout (`row|card` x `comfortable|dense`).
  Map<String, double> _rowHeights = {};

  bool _dense = false;
  bool get dense => _dense;
  set dense(bool value) {
    setState(() => _dense = value);
    _persistRouteSettings();
  }

  TKeyValueMode? _cardKeyValueMode;
  TKeyValueMode get cardKeyValueMode =>
      _cardKeyValueMode ?? widget.config.cardKeyValueMode ?? widget.theme?.mobileCardTheme.mode ?? TKeyValueMode.stackedFlow;
  set cardKeyValueMode(TKeyValueMode value) {
    setState(() => _cardKeyValueMode = value);
    _persistRouteSettings();
  }

  int _viewMode = 0; // 0: Table, 1: Card, 2: Grid
  int get viewMode => _viewMode;
  set viewMode(int value) {
    setState(() => _viewMode = value);
    _persistRouteSettings();
  }

  Map<String, dynamic>? _lastActiveFilters;
  Map<String, dynamic>? _lastArchiveFilters;

  /// Saved filter conditions turned off from their chips, per tab (0 active, 1 archive); same shape as the advanced search.
  final Map<int, Map<String, dynamic>> _disabledFilters = {};

  /// Whether the saved-filter chips don't fit between the tabs and the search, and get a line of their own.
  bool _savedFiltersOnOwnLine = false;

  void _onFiltersMaybeChanged() {
    final a = _listController.value.advancedSearch;
    final b = _archiveListController.value.advancedSearch;
    if (identical(a, _lastActiveFilters) && identical(b, _lastArchiveFilters)) return;
    _lastActiveFilters = a;
    _lastArchiveFilters = b;
    _settingsDebouncer.run(_persistFilters);
  }

  final TDebouncer _settingsDebouncer = TDebouncer(milliseconds: 500);

  void _debouncedPersistRouteSettings() {
    _settingsDebouncer.run(() {
      _persistRouteSettings();
    });
  }

  TTableExpansionMode? _selectedExpansionMode;
  TTableExpansionMode get effectiveExpansionMode => _selectedExpansionMode ?? widget.expandedDetails?.mode ?? widget.expansionMode;
  set expansionMode(TTableExpansionMode mode) {
    setState(() => _selectedExpansionMode = mode);
    _persistRouteSettings();
  }

  TTableExpansionMode? _selectedCreateMode;
  TTableExpansionMode get effectiveCreateMode =>
      _selectedCreateMode ?? widget.expandedDetails?.createMode ?? widget.createMode ?? widget.expansionMode;
  set createMode(TTableExpansionMode mode) {
    setState(() => _selectedCreateMode = mode);
    _persistRouteSettings();
  }

  double? _dialogWidth;
  double get effectiveDialogWidth => _dialogWidth ?? widget.expandedDetails?.dialogWidth ?? widget.dialogWidth ?? 800.0;
  set dialogWidth(double value) {
    setState(() => _dialogWidth = value);
    _debouncedPersistRouteSettings();
  }

  double? _sideOverlayWidth;
  double get effectiveSideOverlayWidth => _sideOverlayWidth ?? widget.expandedDetails?.sideOverlayWidth ?? widget.sideOverlayWidth ?? 650.0;
  set sideOverlayWidth(double value) {
    setState(() => _sideOverlayWidth = value);
    _debouncedPersistRouteSettings();
  }

  double? _createDialogWidth;
  double get effectiveCreateDialogWidth =>
      _createDialogWidth ?? widget.expandedDetails?.createDialogWidth ?? widget.createDialogWidth ?? effectiveDialogWidth;
  set createDialogWidth(double value) {
    setState(() => _createDialogWidth = value);
    _debouncedPersistRouteSettings();
  }

  double? _createSideOverlayWidth;
  double get effectiveCreateSideOverlayWidth =>
      _createSideOverlayWidth ??
      widget.expandedDetails?.createSideOverlayWidth ??
      widget.createSideOverlayWidth ??
      effectiveSideOverlayWidth;
  set createSideOverlayWidth(double value) {
    setState(() => _createSideOverlayWidth = value);
    _debouncedPersistRouteSettings();
  }

  double? _sideOverlayMinWidth;
  double get effectiveSideOverlayMinWidth =>
      _sideOverlayMinWidth ?? widget.expandedDetails?.sideOverlayMinWidth ?? widget.sideOverlayMinWidth ?? 320.0;
  set sideOverlayMinWidth(double? value) {
    setState(() => _sideOverlayMinWidth = value);
  }

  double? _sideOverlayMaxWidth;
  double? get effectiveSideOverlayMaxWidth =>
      _sideOverlayMaxWidth ?? widget.expandedDetails?.sideOverlayMaxWidth ?? widget.sideOverlayMaxWidth;
  set sideOverlayMaxWidth(double? value) {
    setState(() => _sideOverlayMaxWidth = value);
  }

  double? _sideOverlayWidthRatio;
  double? get effectiveSideOverlayWidthRatio =>
      _sideOverlayWidthRatio ?? widget.expandedDetails?.sideOverlayWidthRatio ?? widget.sideOverlayWidthRatio;
  set sideOverlayWidthRatio(double? value) {
    setState(() => _sideOverlayWidthRatio = value);
  }

  double? _createSideOverlayMinWidth;
  double get effectiveCreateSideOverlayMinWidth =>
      _createSideOverlayMinWidth ??
      widget.expandedDetails?.createSideOverlayMinWidth ??
      widget.createSideOverlayMinWidth ??
      effectiveSideOverlayMinWidth;
  set createSideOverlayMinWidth(double? value) {
    setState(() => _createSideOverlayMinWidth = value);
  }

  double? _createSideOverlayMaxWidth;
  double? get effectiveCreateSideOverlayMaxWidth =>
      _createSideOverlayMaxWidth ??
      widget.expandedDetails?.createSideOverlayMaxWidth ??
      widget.createSideOverlayMaxWidth ??
      effectiveSideOverlayMaxWidth;
  set createSideOverlayMaxWidth(double? value) {
    setState(() => _createSideOverlayMaxWidth = value);
  }

  double? _createSideOverlayWidthRatio;
  double? get effectiveCreateSideOverlayWidthRatio =>
      _createSideOverlayWidthRatio ??
      widget.expandedDetails?.createSideOverlayWidthRatio ??
      widget.createSideOverlayWidthRatio ??
      effectiveSideOverlayWidthRatio;
  set createSideOverlayWidthRatio(double? value) {
    setState(() => _createSideOverlayWidthRatio = value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasAppliedThemeItemsPerPage) {
      _hasAppliedThemeItemsPerPage = true;
      final themeSize = (widget.theme ?? context.theme.tableTheme).itemsPerPage;
      if (widget.config.itemsPerPage <= 0 && themeSize != null) _applyItemsPerPageToBoth(themeSize);
    }
    if (!_hasInitializedRouteSettings && (widget.config.persistSettings ?? true)) {
      _hasInitializedRouteSettings = true;
      _restoreRouteSettings();
      _listController.addListener(_onFiltersMaybeChanged);
      _archiveListController.addListener(_onFiltersMaybeChanged);
    }
  }

  /// The controller has already applied the move to its display order: report it as keys (see [TCrudTable.onReorder]).
  void _reportReorder(int from, int to) {
    final rows = _listController.displayItems;
    final anchor = to > from ? to - 1 : to + 1;
    if (from == to || anchor < 0 || anchor >= rows.length || to >= rows.length) return;
    widget.onReorder?.call(rows[to].key, rows[anchor].key);
  }

  @override
  void initState() {
    super.initState();
    _dense = widget.config.dense ?? false;
    _cardKeyValueMode = widget.config.cardKeyValueMode;

    final initialOrder = widget.headers.map((h) => h.text).toList();
    final initialVisibility = {for (var h in widget.headers) h.text: true};

    _isControllerOwned = widget.controller == null;
    _isArchiveControllerOwned = widget.archiveController == null;

    final hasBuilder =
        widget.expandedBuilder != null || widget.expandedDetails?.builder != null || widget.expandedDetails?.createBuilder != null;
    final autoExpandFirst = widget.expandedDetails?.autoExpandFirst ?? false;
    final autoSelectFirst = widget.expandedDetails?.autoSelectFirst ?? false;
    final initialSampleItems = widget.items ?? widget.archivedItems;
    final List<TFilterDef<T>> initialFilterDefs = widget.filters ??
        widget.config.filters ??
        TTableHeader.autoGenerateFilterDefs<T, K>(widget.headers, sampleItems: initialSampleItems);

    _listController = widget.controller ??
        TListController<T, K>(
          itemsPerPage: widget.config.itemsPerPage,
          items: widget.items ?? [],
          onLoad: widget.onLoad,
          loading: widget.items == null && widget.onLoad == null,
          searchDelay: widget.searchDelay,
          itemKey: widget.itemKey,
          itemToString: widget.itemToString,
          itemChildren: widget.itemChildren,
          reorderable: widget.onReorder != null,
          onReorder: _reportReorder,
          expansionMode: hasBuilder ? TExpansionMode.single : TExpansionMode.none,
          autoExpandFirst: autoExpandFirst,
          autoSelectFirst: autoSelectFirst,
          filterDefs: initialFilterDefs,
          selectionMode: widget.config.enableBulkActions ? TSelectionMode.multiple : TSelectionMode.none,
          additional: {
            'headerOrder': initialOrder,
            'headerVisibility': initialVisibility,
          },
        );

    assert(
      widget.controller == null || !widget.config.enableBulkActions || widget.controller!.selectionMode == TSelectionMode.multiple,
      'TCrudConfig.enableBulkActions is true but the caller-supplied controller '
      'was not constructed with selectionMode: TSelectionMode.multiple -- '
      'TListController.selectionMode is set once at construction and cannot '
      'be changed afterwards.',
    );

    if (widget.controller != null) {
      widget.controller!.updateFilterDefs(initialFilterDefs);
      final additional = Map<String, dynamic>.from(_listController.value.additional);
      if (!additional.containsKey('headerOrder')) {
        additional['headerOrder'] = initialOrder;
      }
      if (!additional.containsKey('headerVisibility')) {
        additional['headerVisibility'] = initialVisibility;
      }
      _listController.updateState(
        who: 'initHeaderState',
        additional: additional,
      );
    }

    if (isFilterTabs && tabs.isNotEmpty) {
      _filterTab = tabs[widget.config.initialTabIndex.clamp(0, tabs.length - 1)].value;
      _listController.tab = _filterTab;
    }

    widget.onControllerReady?.call(_listController);

    _archiveListController = widget.archiveController ??
        TListController<T, K>(
          itemsPerPage: widget.config.itemsPerPage,
          items: widget.archivedItems ?? [],
          onLoad: widget.onArchiveLoad,
          searchDelay: widget.searchDelay,
          itemKey: _listController.itemKey,
          itemToString: widget.itemToString,
          itemChildren: widget.itemChildren,
          expansionMode: hasBuilder ? TExpansionMode.single : TExpansionMode.none,
          autoExpandFirst: autoExpandFirst,
          autoSelectFirst: autoSelectFirst,
          filterDefs: initialFilterDefs,
          selectionMode: widget.config.enableBulkActions ? TSelectionMode.multiple : TSelectionMode.none,
          additional: {
            'headerOrder': initialOrder,
            'headerVisibility': initialVisibility,
          },
        );

    assert(
      widget.archiveController == null ||
          !widget.config.enableBulkActions ||
          widget.archiveController!.selectionMode == TSelectionMode.multiple,
      'TCrudConfig.enableBulkActions is true but the caller-supplied archiveController '
      'was not constructed with selectionMode: TSelectionMode.multiple -- '
      'TListController.selectionMode is set once at construction and cannot '
      'be changed afterwards.',
    );

    if (widget.archiveController != null) {
      widget.archiveController!.updateFilterDefs(initialFilterDefs);
      final additional = Map<String, dynamic>.from(_archiveListController.value.additional);
      if (!additional.containsKey('headerOrder')) {
        additional['headerOrder'] = initialOrder;
      }
      if (!additional.containsKey('headerVisibility')) {
        additional['headerVisibility'] = initialVisibility;
      }
      _archiveListController.updateState(
        who: 'initHeaderStateArchive',
        additional: additional,
      );
    }

    widget.onArchiveControllerReady?.call(_archiveListController);
  }

  @override
  void didUpdateWidget(covariant TCrudTable<T, K, F> oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.headers != widget.headers) {
      _reconcileHeaders(_headerOrder, _headerVisibility);
    }

    if (oldWidget.headers != widget.headers || oldWidget.filters != widget.filters || oldWidget.config.filters != widget.config.filters) {
      _listController.updateFilterDefs(effectiveFilterDefs);
      _archiveListController.updateFilterDefs(effectiveFilterDefs);
    }

    if (oldWidget.config.dense != widget.config.dense && widget.config.dense != null) {
      _dense = widget.config.dense!;
    }

    if (oldWidget.config.cardKeyValueMode != widget.config.cardKeyValueMode && widget.config.cardKeyValueMode != null) {
      _cardKeyValueMode = widget.config.cardKeyValueMode!;
    }

    // Client-side rows: null is "still loading"; a list (first or new) replaces the rows in place.
    if (widget.onLoad == null && !identical(oldWidget.items, widget.items)) {
      final items = widget.items;
      if (items == null) {
        if (oldWidget.items != null) _listController.updateLoading();
      } else if (oldWidget.items == null || !oldWidget.items!.listEquals(items)) {
        _listController.updateItems(items);
      }
    }

    if ((oldWidget.archivedItems != null && widget.archivedItems != null) && !oldWidget.archivedItems!.listEquals(widget.archivedItems!)) {
      _archiveListController.updateItems(widget.archivedItems ?? []);
    }

    if (oldWidget.refreshKey != widget.refreshKey) {
      if (_listController.isServerSide) _listController.handleRefresh();
      if (_archiveListController.isServerSide) _archiveListController.handleRefresh();
    }
  }

  @override
  void dispose() {
    _listController.removeListener(_onFiltersMaybeChanged);
    _archiveListController.removeListener(_onFiltersMaybeChanged);
    _settingsDebouncer.dispose();
    _rowFxTick.dispose();
    _permissionCache.clear();
    if (_isControllerOwned) {
      _listController.dispose();
    }
    if (_isArchiveControllerOwned) {
      _archiveListController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final baseTableTheme = widget.theme ?? theme.tableTheme;
    final tableTheme = widget.shrinkWrap ? baseTableTheme.copyWith(shrinkWrap: true) : baseTableTheme;

    Widget headerContent(BuildContext ctx) {
      final customHeader = widget.header ?? widget.headerBuilder?.call(ctx) ?? tableTheme.headerBuilder?.call(ctx);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (customHeader != null) ...[
            customHeader,
            const SizedBox(height: 16),
          ],
          LayoutBuilder(builder: _buildTopBar),
        ],
      );
    }

    // The layout adds no right inset (so scrollbars sit at the screen edge); the table pads its own
    // content instead. Mobile also loses the left inset.
    final isMobile = context.isMobile;
    final left = isMobile ? _kMobilePageInset : 0.0;
    final right = isMobile ? _kMobilePageInset : _kDesktopPageInset;
    final basePadding = widget.padding ?? tableTheme.padding ?? EdgeInsets.zero;
    return _buildContent(
      theme,
      tableTheme.copyWith(
        padding: basePadding.copyWith(left: basePadding.left + left, right: basePadding.right + right),
        headerBuilder: (c) => Padding(padding: EdgeInsets.only(left: left, right: right), child: headerContent(c)),
      ),
    );
  }

  // Getters for child classes
  bool get hasArchive => widget.archivedItems != null || widget.onArchiveLoad != null || widget.archiveController != null;
  bool get showTabs => hasArchive || widget.config.tabs != null;

  /// Whether [TCrudConfig.tabs] filter one list (no archive, no per-tab contents).
  bool get isFilterTabs => widget.config.tabs != null && !hasArchive && widget.config.tabContents.isEmpty;
  List<TTab> get tabs => widget.config.tabs ?? const [TTab(text: "Active", value: 0), TTab(text: "Archive", value: 1)];
  bool get canCreate => widget.createForm != null && widget.onCreate != null;

  /// Whether the View action is available: an explicit [onView] or expandable details to open.
  bool get canView => widget.onView != null || widget.expandedBuilder != null || widget.expandedDetails?.builder != null;
  bool get canEdit => widget.editForm != null && widget.onEdit != null;

  /// Without an archive, deleting removes an active row: Delete is one of its actions (with an archive it is the archived rows' "delete permanently").
  bool get deletesActive => widget.onDelete != null && widget.onArchive == null;

  bool get hasActiveActions =>
      canView ||
      canEdit ||
      widget.onArchive != null ||
      deletesActive ||
      widget.config.activeActions.isNotEmpty ||
      widget.config.rowActions != null;
  bool get hasArchiveActions => canView || widget.onRestore != null || widget.onDelete != null || widget.config.archiveActions.isNotEmpty;

  /// Inferred or explicit filter definitions for the table.
  List<TFilterDef<T>> get effectiveFilterDefs {
    final manual = widget.filters ?? widget.config.filters;
    if (manual != null) return manual.cast<TFilterDef<T>>();
    List<T>? sampleItems;
    if (currentTab == 0) {
      sampleItems = widget.items;
      if (sampleItems == null || sampleItems.isEmpty) {
        try {
          sampleItems = _listController.localItems;
        } catch (_) {}
      }
    } else {
      sampleItems = widget.archivedItems;
      if (sampleItems == null || sampleItems.isEmpty) {
        try {
          sampleItems = _archiveListController.localItems;
        } catch (_) {}
      }
    }
    return TTableHeader.autoGenerateFilterDefs(widget.headers, sampleItems: sampleItems);
  }

  /// Whether the currently active tab uses server-side data loading.
  bool get isCurrentServerSide {
    if (currentTab == 0) {
      return widget.onLoad != null || _listController.isServerSide;
    } else {
      return widget.onArchiveLoad != null || _archiveListController.isServerSide;
    }
  }

  /// Whether to display the filter button in the top bar.
  bool get shouldShowFilterButton {
    final showFilter = widget.config.showFilter ?? true;
    if (!showFilter) return false;

    final manualFilters = widget.filters ?? widget.config.filters;
    if (isCurrentServerSide) {
      return manualFilters != null && manualFilters.isNotEmpty;
    }

    return effectiveFilterDefs.isNotEmpty;
  }

  // Getters for controllers and notifiers
  TListController<T, K> get listController => _listController;
  TListController<T, K> get archiveListController => _archiveListController;
  int get currentTab => _currentTab;
  set currentTab(int value) => setState(() => _currentTab = value);
  Object? get filterTab => _filterTab;
  set filterTab(Object? value) => setState(() => _filterTab = value);
}
