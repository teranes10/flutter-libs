part of 'crud_table.dart';

/// Defines the content for a specific tab in [TCrudTable].
class TCrudTableContent<T, K> {
  /// The headers specific to this tab's table.
  final List<TTableHeader<T, K>> headers;

  /// The list controller managing data for this tab.
  final TListController<T, K> controller;

  /// Creates a content definition for a CRUD table tab.
  TCrudTableContent({required this.headers, required this.controller});
}

extension _TCrudTableBuilderExt<T, K, F extends TFormBase> on _TCrudTableState<T, K, F> {
  Widget _buildContent(TWidgetThemeExtension theme, TTableTheme tableTheme) {
    Widget buildTable({
      required List<TTableHeader<T, K>> headers,
      required TListController<T, K> controller,
    }) {
      return LayoutBuilder(
        builder: (context, constraints) {
          TTableTheme effectiveTheme = tableTheme.copyWith(
            mobileCardTheme: tableTheme.mobileCardTheme.copyWith(
              mode: cardKeyValueMode,
            ),
          );
          if (viewMode == 1) {
            effectiveTheme = effectiveTheme.copyWith(forceCardStyle: true, grid: null);
          } else if (viewMode == 2) {
            effectiveTheme = effectiveTheme.copyWith(
              forceCardStyle: false,
              grid: TGridMode.masonry,
              gridDelegate: (context) => context.isMobile ? TGridDelegate(crossAxisCount: 1) : TGridDelegate(maxCrossAxisExtent: 350),
            );
          } else {
            effectiveTheme = effectiveTheme.copyWith(forceCardStyle: false, grid: null);
          }

          return TDataTable<T, K>(
            key: const ValueKey('table_layout'),
            theme: effectiveTheme.copyWith(dense: dense),
            optionalPaginationBar: widget.config.optionalPaginationBar,
            rowHeightHint: _rowHeightHint,
            onRowHeightMeasured: _recordRowHeight,
            headers: headers,
            controller: controller,
            itemsPerPageOptions: widget.config.itemsPerPageOptions,
            onItemsPerPageChanged: _onUserItemsPerPageChanged,
            rowBuilder: _fxRowBuilder(controller),
            rowColorBuilder: widget.rowColorBuilder,
            rowAccentBuilder: widget.rowAccentBuilder,
            mobileCardBuilder: widget.mobileCardBuilder, //_defaultMobileCard
            details: (widget.expandedDetails != null)
                ? widget.expandedDetails!.copyWith(
                    mode: effectiveExpansionMode,
                    createMode: effectiveCreateMode,
                    dialogWidth: effectiveDialogWidth,
                    createDialogWidth: effectiveCreateDialogWidth,
                    sideOverlayWidth: effectiveSideOverlayWidth,
                    createSideOverlayWidth: effectiveCreateSideOverlayWidth,
                    sideOverlayMinWidth: effectiveSideOverlayMinWidth,
                    sideOverlayMaxWidth: effectiveSideOverlayMaxWidth,
                    sideOverlayWidthRatio: effectiveSideOverlayWidthRatio,
                    createSideOverlayMinWidth: effectiveCreateSideOverlayMinWidth,
                    createSideOverlayMaxWidth: effectiveCreateSideOverlayMaxWidth,
                    createSideOverlayWidthRatio: effectiveCreateSideOverlayWidthRatio,
                    showExpandIcon: false,
                    expandOnRowTap: false,
                  )
                : TTableDetails<T, K>(
                    mode: effectiveExpansionMode,
                    createMode: effectiveCreateMode,
                    dialogWidth: effectiveDialogWidth,
                    createDialogWidth: effectiveCreateDialogWidth,
                    sideOverlayWidth: effectiveSideOverlayWidth,
                    createSideOverlayWidth: effectiveCreateSideOverlayWidth,
                    sideOverlayMinWidth: effectiveSideOverlayMinWidth,
                    sideOverlayMaxWidth: effectiveSideOverlayMaxWidth,
                    sideOverlayWidthRatio: effectiveSideOverlayWidthRatio,
                    createSideOverlayMinWidth: effectiveCreateSideOverlayMinWidth,
                    createSideOverlayMaxWidth: effectiveCreateSideOverlayMaxWidth,
                    createSideOverlayWidthRatio: effectiveCreateSideOverlayWidthRatio,
                    showExpandIcon: false,
                    expandOnRowTap: false,
                    builder: widget.expandedBuilder ?? (ctx, item, index) => _defaultDetails(ctx, headers, item, index),
                    createBuilder: _buildInlineCreateBuilder(),
                    // The create panel is titled like the button that opened it ("New vehicle"), not a generic "Create".
                    createTitle: (_) => widget.config.effectiveAddButtonText,
                    itemTitle: widget.itemTitle,
                    itemSubTitle: widget.itemSubTitle,
                    itemDescription: widget.itemDescription,
                    itemImageUrl: widget.itemImageUrl,
                    itemInfo: widget.itemInfo,
                    itemHighlights: widget.itemHighlights,
                    itemInfoGridInline: widget.itemInfoGridInline,
                    actions: (item) {
                      final buttonItems = controller == listController
                          ? _buildActiveActionButtons(theme, item)
                          : (controller == archiveListController ? _buildArchiveActionButtons(theme, item) : <TButtonGroupItem>[]);
                      // The details panel is already the view, so its header omits the View action.
                      return buttonItems.where((b) => b.tooltip != 'View').map((b) {
                        final button = TButton(
                          type: TButtonType.softText,
                          icon: b.icon,
                          color: b.color,
                          tooltip: b.tooltip,
                          permission: b.permission,
                          onDenied: b.onDenied,
                          semanticIdentifier: b.semanticIdentifier,
                          onPressed: b.onPressed,
                        );
                        return b.wrap?.call(button) ?? button;
                      }).toList();
                    },
                  ),
          );
        },
      );
    }

    return TLazyIndexedStack(
      index: currentTab,
      children: [
        (_) => buildTable(headers: _buildActiveHeaders(theme), controller: listController),
        (_) => buildTable(headers: _buildArchiveHeaders(theme), controller: archiveListController),
        ...widget.config.tabContents.map((x) => (_) => buildTable(headers: x.headers, controller: x.controller))
      ],
    );
  }

  // Widget _defaultMobileCard(BuildContext ctx, TListItem<T, K> item, int index, VoidCallback? onTap) {
  //   final children = widget.itemChildren?.call(item.data);
  //   final hasChildren = children != null && children.isNotEmpty;

  //   return TTile(
  //     title: widget.itemTitle?.call(item.data),
  //     subtitle: widget.itemSubTitle?.call(item.data),
  //     imageUrl: widget.itemImageUrl?.call(item.data),
  //     iconSize: 56,
  //     spacing: 12,
  //     trailing: hasChildren ? TChip(text: '${children.length}', size: TChipSize.sm, type: TVariant.tonal) : null,
  //   ).card(
  //     padding: const EdgeInsetsGeometry.all(8),
  //     onTap: hasChildren ? () => _openChildrenPage(ctx, item, children) : onTap,
  //   );
  // }

  /// Hierarchical items drill down on cards: each level is its own page that
  /// lists the children of the tapped item with the same table configuration.
  // void _openChildrenPage(BuildContext ctx, TListItem<T, K> item, List<T> children) {
  //   final hasTabs = widget.config.tabs != null || widget.config.tabContents.isNotEmpty;
  //   Navigator.of(ctx).push(
  //     MaterialPageRoute<void>(
  //       builder: (_) => Scaffold(
  //         appBar: AppBar(title: Text(widget.itemTitle?.call(item.data) ?? '')),
  //         body: TCrudTable<T, K, F>(
  //           headers: widget.headers,
  //           items: children,
  //           itemKey: _listController.itemKey,
  //           itemChildren: widget.itemChildren,
  //           createForm: widget.createForm,
  //           editForm: widget.editForm,
  //           onCreate: widget.onCreate,
  //           onView: widget.onView,
  //           onEdit: widget.onEdit,
  //           onArchive: widget.onArchive,
  //           onRestore: widget.onRestore,
  //           onDelete: widget.onDelete,
  //           config: hasTabs ? const TCrudConfig() : widget.config,
  //           expandedBuilder: widget.expandedBuilder,
  //           expandedDetails: widget.expandedDetails,
  //           expansionMode: widget.expansionMode,
  //           createMode: widget.createMode,
  //           itemTitle: widget.itemTitle,
  //           itemSubTitle: widget.itemSubTitle,
  //           itemDescription: widget.itemDescription,
  //           itemImageUrl: widget.itemImageUrl,
  //           itemInfo: widget.itemInfo,
  //           itemHighlights: widget.itemHighlights,
  //           itemInfoGridInline: widget.itemInfoGridInline,
  //           theme: widget.theme,
  //           rowBuilder: widget.rowBuilder,
  //           rowColorBuilder: widget.rowColorBuilder,
  //           mobileCardBuilder: widget.mobileCardBuilder,
  //           filters: widget.filters,
  //         ),
  //       ),
  //     ),
  //   );
  // }

  Widget _defaultDetails(BuildContext ctx, List<TTableHeader<T, K>> headers, TListItem<T, K> item, int index) {
    return TKeyValueSection(
      theme: ctx.theme.tableTheme.mobileCardTheme,
      mode: cardKeyValueMode,
      values: TKeyValue.mapHeaders(ctx, headers.where((h) => h.showInDetails).toList(), item, index),
    );
  }

  /// Splits row actions into flat (inline) vs. menu buttons dynamically by count, instead of
  /// each button's static `showFlat` config: the first two (view+edit, or view+restore) stay
  /// flat as the primary actions; the third (archive, or delete) stays flat only when it's the
  /// only extra action (3 total); any further actions always collapse into the overflow menu.
  (List<TButtonGroupItem> flat, List<TButtonGroupItem> menu) _splitRowActions(List<TButtonGroupItem> buttons) {
    if (buttons.length <= 3) return (buttons, const []);
    return (buttons.sublist(0, 2), buttons.sublist(2));
  }

  /// Columns are keyed by title: a page that brings its own "Actions" column would silently replace the built-in one (and with it View/Edit, the
  /// only way to open a row's details). The built-in column then gets its own title so both stay.
  String get _builtInActionsTitle => widget.headers.any((h) => h.text == 'Actions') ? 'Details' : 'Actions';

  List<TTableHeader<T, K>> _buildActiveHeaders(TWidgetThemeExtension theme) {
    final headers = List<TTableHeader<T, K>>.from(widget.headers);
    if (!widget.config.showActions || !hasActiveActions) return headers;

    final rowActions = widget.config.rowActions;
    // The built-in actions keep their placement rule; the page's own row actions follow them, inline or in the menu as each asks.
    (List<TButtonGroupItem>, List<TButtonGroupItem>) place(T data) {
      final builtIn = _buildActiveActionButtons(theme, data);
      final (flat, menu) = widget.config.flatActions ? (builtIn, const <TButtonGroupItem>[]) : _splitRowActions(builtIn);
      final own = rowActions?.call(data) ?? const <TButtonGroupItem>[];
      return (
        [...flat, ...own.where((b) => widget.config.flatActions || b.showFlat)],
        [...menu, ...own.where((b) => !widget.config.flatActions && !b.showFlat)],
      );
    }

    List<TButtonGroupItem> cell(T data) {
      final (flat, menu) = place(data);
      final result = <TButtonGroupItem>[...flat];
      if (menu.length == 1) {
        result.add(menu.first);
      } else if (menu.isNotEmpty) {
        result.add(TButtonGroupItem(child: _buildActionMenu(context, theme, menu)));
      }
      return result;
    }

    if (rowActions != null) {
      // Row actions differ per row and may carry text: the column is as wide as each row's buttons, not a fixed count of icons.
      headers.add(TTableHeader<T, K>.actions(
        text: _builtInActionsTitle,
        (item) => cell(item.data),
        widthEstimator: (data) {
          final (flat, menu) = place(data);
          double w = 16;
          for (final b in flat) {
            w += b.text == null ? widget.config.actionButtonWidth : 40 + b.text!.length * 7.5;
          }
          if (menu.isNotEmpty) w += widget.config.actionButtonWidth;
          return w;
        },
      ));
    } else if (widget.config.flatActions) {
      headers.add(TTableHeader<T, K>.actions(
        text: _builtInActionsTitle,
        (item) => _buildActiveActionButtons(theme, item.data),
        count: _activeActionsCount(),
        maxWidth: widget.config.actionButtonWidth * _activeActionsCount(),
      ));
    } else {
      final visibleCount = _effectiveActiveVisibleCount();
      headers.add(TTableHeader<T, K>.actions(
        text: _builtInActionsTitle,
        (item) => cell(item.data),
        count: visibleCount,
        maxWidth: (widget.config.actionButtonWidth * visibleCount).clamp(75.0, 300.0),
      ));
    }

    return headers;
  }

  List<TTableHeader<T, K>> _buildArchiveHeaders(TWidgetThemeExtension theme) {
    final headers = List<TTableHeader<T, K>>.from(widget.headers);

    if (widget.config.showActions && hasArchiveActions) {
      if (widget.config.flatActions) {
        headers.add(TTableHeader<T, K>.actions(
          text: _builtInActionsTitle,
          (item) => _buildArchiveActionButtons(theme, item.data),
          count: _archiveActionsCount(),
          maxWidth: widget.config.actionButtonWidth * _archiveActionsCount(),
        ));
      } else {
        final visibleCount = _effectiveArchiveVisibleCount();
        headers.add(TTableHeader<T, K>.actions(
          text: _builtInActionsTitle,
          (item) {
            final buttons = _buildArchiveActionButtons(theme, item.data);
            final (flatButtons, menuButtons) = _splitRowActions(buttons);

            final result = <TButtonGroupItem>[...flatButtons];
            if (menuButtons.length == 1) {
              result.add(menuButtons.first);
            } else if (menuButtons.isNotEmpty) {
              result.add(TButtonGroupItem(
                child: _buildActionMenu(context, theme, menuButtons),
              ));
            }
            return result;
          },
          count: visibleCount,
          maxWidth: (widget.config.actionButtonWidth * visibleCount).clamp(75.0, 300.0),
        ));
      }
    }

    return headers;
  }

  Widget _buildActionMenu(BuildContext context, TWidgetThemeExtension theme, List<TButtonGroupItem> buttons) {
    if (buttons.isEmpty) return const SizedBox.shrink();

    final dropdownItems = buttons.map((button) {
      return TDropdownItem(
        icon: button.icon,
        text: button.tooltip ?? button.text,
        color: button.color,
        permission: button.permission,
        onDenied: button.onDenied,
        onTap: () {
          if (button.onPressed != null) {
            button.onPressed!(TButtonPressOptions(stopLoading: () {}));
          } else if (button.onTap != null) {
            button.onTap!();
          }
        },
      );
    }).toList();

    return TDropdown(
      items: dropdownItems,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        // `TButtonGroup` wraps this `child` in a TButton sized TButtonSize.sm, which already
        // supplies the minW/minH + padding that size every other icon button in the row — so
        // just provide the bare icon here. Wrapping it in an extra sized box double-pads it,
        // making this trigger visibly wider (and so, more gap before it) than its siblings.
        child: Semantics(
          button: true,
          label: 'More actions',
          identifier: 'row-action-menu',
          excludeSemantics: true,
          child: TIcon.raw(
            HugeIcons.strokeRoundedMoreVertical,
            size: TButtonSize.sm.icon,
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  int _activeActionsCount() {
    int count = 0;

    if (canView && _crudVisible(_perms?.view)) {
      count++;
    }
    if (canEdit && _crudVisible(_perms?.edit)) {
      count++;
    }
    if (widget.onArchive != null && _crudVisible(_perms?.archive)) {
      count++;
    }
    if (deletesActive && _crudVisible(_perms?.delete)) {
      count++;
    }

    count += widget.config.activeActions.length;

    return count;
  }

  int _effectiveActiveVisibleCount() {
    int total = 0;

    if (canView && _crudVisible(_perms?.view)) total++;
    if (canEdit && _crudVisible(_perms?.edit)) total++;
    if (widget.onArchive != null && _crudVisible(_perms?.archive)) total++;
    if (deletesActive && _crudVisible(_perms?.delete)) total++;
    total += widget.config.activeActions.length;

    return total <= 3 ? total : 3;
  }

  List<TButtonGroupItem> _buildActiveActionButtons(TWidgetThemeExtension theme, T item) {
    final buttons = <TButtonGroupItem>[];

    if (canView && _crudVisible(_perms?.view) && canPerformActionSync(item, widget.config.canView, key: 'view')) {
      buttons.add(TButtonGroupItem(
        tooltip: 'View',
        semanticIdentifier: 'row-action-view',
        icon: HugeIcons.strokeRoundedView,
        color: theme.success,
        // `_splitRowActions` decides flat-vs-menu placement by count/position; every button
        // here is built as flat so that placement isn't re-collapsed by `TTableHeader.actions`'s
        // own showFlat-based regrouping downstream.
        showFlat: true,
        permission: _perms?.view,
        onDenied: _crudDenied(_perms?.view),
        onPressed: (_) => handleView(item, _listController),
      ));
    }

    if (canEdit && _crudVisible(_perms?.edit) && canPerformActionSync(item, widget.config.canEdit, key: 'edit')) {
      buttons.add(TButtonGroupItem(
        tooltip: 'Edit',
        semanticIdentifier: 'row-action-edit',
        icon: HugeIcons.strokeRoundedEdit03,
        color: theme.info,
        showFlat: true,
        permission: _perms?.edit,
        onDenied: _crudDenied(_perms?.edit),
        onPressed: (_) => handleEdit(item),
      ));
    }

    // The page's own actions come after View / Edit and before the destructive Archive / Delete.
    for (final action in widget.config.activeActions) {
      if (_crudVisible(action.permission, action.onDenied) &&
          canPerformActionSync(item, action.canPerform, key: 'custom:${action.tooltip}')) {
        buttons.add(TButtonGroupItem(
          tooltip: action.tooltip,
          semanticIdentifier: 'row-action-${action.tooltip.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
          icon: action.icon,
          color: action.color,
          showFlat: true,
          permission: action.permission,
          onDenied: _crudDenied(action.permission, action.onDenied),
          onPressed: (_) => performAction(() => action.onPressed(item)),
        ));
      }
    }

    if (widget.onArchive != null && _crudVisible(_perms?.archive) && canPerformActionSync(item, widget.config.canArchive, key: 'archive')) {
      buttons.add(TButtonGroupItem(
        tooltip: 'Archive',
        semanticIdentifier: 'row-action-archive',
        icon: HugeIcons.strokeRoundedArchiveArrowDown,
        color: theme.danger,
        showFlat: true,
        permission: _perms?.archive,
        onDenied: _crudDenied(_perms?.archive),
        onTap: () {}, // enabled so the button shows hover; the wrap popover handles the tap
        wrap: (button) => TPopoverService.confirmArchive(context,
            name: widget.itemTitle?.call(item), onConfirm: () => handleArchive(item), child: button),
      ));
    }

    if (deletesActive && _crudVisible(_perms?.delete) && canPerformActionSync(item, widget.config.canDelete, key: 'delete')) {
      buttons.add(TButtonGroupItem(
        tooltip: 'Delete',
        semanticIdentifier: 'row-action-delete',
        icon: HugeIcons.strokeRoundedDelete02,
        color: theme.danger,
        showFlat: true,
        permission: _perms?.delete,
        onDenied: _crudDenied(_perms?.delete),
        onTap: () {}, // enabled so the button shows hover; the wrap popover handles the tap
        wrap: (button) => TPopoverService.confirmDelete(context,
            name: widget.itemTitle?.call(item), onConfirm: () => handleDelete(item, _listController), child: button),
      ));
    }

    return buttons;
  }

  int _archiveActionsCount() {
    int count = 0;

    if (canView && _crudVisible(_perms?.view)) {
      count++;
    }
    if (widget.onRestore != null && _crudVisible(_perms?.restore)) {
      count++;
    }
    if (widget.onDelete != null && _crudVisible(_perms?.delete)) {
      count++;
    }

    count += widget.config.archiveActions.length;

    return count;
  }

  int _effectiveArchiveVisibleCount() {
    int total = 0;

    if (canView && _crudVisible(_perms?.view)) total++;
    if (widget.onRestore != null && _crudVisible(_perms?.restore)) total++;
    if (widget.onDelete != null && _crudVisible(_perms?.delete)) total++;
    total += widget.config.archiveActions.length;

    return total <= 3 ? total : 3;
  }

  List<TButtonGroupItem> _buildArchiveActionButtons(TWidgetThemeExtension theme, T item) {
    final buttons = <TButtonGroupItem>[];

    // View action
    if (canView && _crudVisible(_perms?.view) && canPerformActionSync(item, widget.config.canView, key: 'view')) {
      buttons.add(TButtonGroupItem(
        tooltip: 'View',
        semanticIdentifier: 'row-action-view',
        icon: HugeIcons.strokeRoundedView,
        color: theme.success,
        showFlat: true,
        permission: _perms?.view,
        onDenied: _crudDenied(_perms?.view),
        onPressed: (_) => handleView(item, _archiveListController),
      ));
    }

    // Restore action
    if (widget.onRestore != null && _crudVisible(_perms?.restore) && canPerformActionSync(item, widget.config.canRestore, key: 'restore')) {
      buttons.add(TButtonGroupItem(
        tooltip: 'Restore',
        semanticIdentifier: 'row-action-restore',
        icon: HugeIcons.strokeRoundedArchiveRestore,
        color: theme.info,
        showFlat: true,
        permission: _perms?.restore,
        onDenied: _crudDenied(_perms?.restore),
        onTap: () {}, // enabled so the button shows hover; the wrap popover handles the tap
        wrap: (button) => TPopoverService.confirmRestore(context,
            name: widget.itemTitle?.call(item), onConfirm: () => handleRestore(item), child: button),
      ));
    }

    // Delete permanently action
    if (widget.onDelete != null && _crudVisible(_perms?.delete) && canPerformActionSync(item, widget.config.canDelete, key: 'delete')) {
      buttons.add(TButtonGroupItem(
        tooltip: 'Delete',
        semanticIdentifier: 'row-action-delete',
        icon: HugeIcons.strokeRoundedDelete02,
        color: theme.danger,
        showFlat: true,
        permission: _perms?.delete,
        onDenied: _crudDenied(_perms?.delete),
        onTap: () {}, // enabled so the button shows hover; the wrap popover handles the tap
        wrap: (button) => TPopoverService.confirmDelete(context,
            name: widget.itemTitle?.call(item), onConfirm: () => handleDelete(item, _archiveListController), child: button),
      ));
    }

    // Custom actions for archive table
    for (final action in widget.config.archiveActions) {
      if (_crudVisible(action.permission, action.onDenied) &&
          canPerformActionSync(item, action.canPerform, key: 'custom:${action.tooltip}')) {
        buttons.add(TButtonGroupItem(
          tooltip: action.tooltip,
          semanticIdentifier: 'row-action-${action.tooltip.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
          icon: action.icon,
          color: action.color,
          showFlat: true,
          permission: action.permission,
          onDenied: _crudDenied(action.permission, action.onDenied),
          onPressed: (_) => performAction(() => action.onPressed(item)),
        ));
      }
    }

    return buttons;
  }

  TCrudPermissions? get _perms => widget.config.permissions;

  TAuthResult _crudAuth(Object? permission, [TAuthMode? onDenied]) =>
      context.authResolve(permission, target: TAuthTarget.crudAction, onDenied: onDenied ?? _perms?.onDenied);

  /// False when the action is removed by permission (denied + hide).
  bool _crudVisible(Object? permission, [TAuthMode? onDenied]) => !_crudAuth(permission, onDenied).isHidden;

  /// The explicit denied mode to hand to a widget, or null when allowed.
  TAuthMode? _crudDenied(Object? permission, [TAuthMode? onDenied]) {
    final r = _crudAuth(permission, onDenied);
    return r.isAllowed ? null : r.mode;
  }
}
