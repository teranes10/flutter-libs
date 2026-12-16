part of 'crud_table.dart';

class _TCrudInlineForm<T, K, F extends TFormBase> extends StatefulWidget {
  final F form;
  final Future<bool> Function(BuildContext ctx, F form) onSave;
  final VoidCallback onCancel;

  const _TCrudInlineForm({
    super.key,
    required this.form,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_TCrudInlineForm<T, K, F>> createState() => _TCrudInlineFormState<T, K, F>();
}

class _TCrudInlineFormState<T, K, F extends TFormBase> extends State<_TCrudInlineForm<T, K, F>> {
  late F _form;
  TError? _serverError;
  final GlobalKey _errorKey = GlobalKey();
  bool _isLoading = false;
  final _formController = TFormController();
  ValueNotifier<TFormType>? _formType;
  TTableDetailsActions? _hostActions;

  @override
  void initState() {
    super.initState();
    _form = widget.form;
    if (_form.hasSubForms) {
      _formType = ValueNotifier(TFormTypePersistence.getInitialType(context, _form));
      TFormTypePersistence.loadPersistedType(context, _form, _formType!);
    }
  }

  Widget? get _toggle => _formType == null
      ? null
      : TFormTypeToggleSwitch(
          notifier: _formType!,
          types: _form.availableFormTypes,
          onChanged: (type) => TFormTypePersistence.saveType(context, _form, type),
        );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = TTableDetailsActions.maybeOf(context);
    if (host?.actions == _hostActions?.actions) return;
    _hostActions?.actions.value = null;
    _hostActions = host;
    final toggle = _toggle;
    if (host != null && toggle != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _hostActions?.actions == host.actions) host.actions.value = toggle;
      });
    }
  }

  @override
  void dispose() {
    final host = _hostActions;
    if (host != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          host.actions.value = null;
        } catch (_) {}
      });
    }
    _formType?.dispose();
    _formController.dispose();
    super.dispose();
  }

  void _scrollToError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scrollable = Scrollable.maybeOf(context);
      if (scrollable != null && scrollable.position.hasPixels) {
        scrollable.position.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      } else if (_errorKey.currentContext != null) {
        Scrollable.ensureVisible(
          _errorKey.currentContext!,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _handleSave(Future<void> Function() clearDraft) async {
    setState(() {
      _isLoading = true;
      _serverError = null;
    });

    try {
      final shouldSave = await _form.onSave(context);
      if (!shouldSave || !mounted) {
        return;
      }
      if (await widget.onSave(context, _form)) await clearDraft();
    } catch (e) {
      if (mounted) {
        final err = TError.from(e);
        setState(() {
          _serverError = err;
        });
        _scrollToError();
        TToastService.error(context, null, null, TError.from(e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => TFormDraftScope(form: _form, controller: _formController, builder: _buildForm);

  Widget _buildForm(BuildContext context, Future<void> Function() clearDraft) {
    final form = TFormBuilder(input: _form, controller: _formController);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_serverError != null && _serverError!.hasError)
          KeyedSubtree(
            key: _errorKey,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              child: TErrorBuilder(error: _serverError!),
            ),
          ),
        if (_formType != null) ...[
          if (_hostActions == null) Align(alignment: Alignment.centerRight, child: _toggle),
          TFormTypeScope(formTypeNotifier: _formType!, child: form),
        ] else ...[
          const SizedBox(height: 10),
          form,
        ],
        Padding(
          padding: EdgeInsets.only(top: context.isDesktop ? 24 : 16),
          child: TFormActions(
            controller: _formController,
            form: _form,
            loading: _isLoading,
            onCancel: () {
              clearDraft();
              widget.onCancel();
            },
            onSave: () => _handleSave(clearDraft),
          ),
        )
      ],
    );
  }
}

extension _TCrudTableFormExt<T, K, F extends TFormBase> on _TCrudTableState<T, K, F> {
  TTableCreateBuilder<T, K>? _buildInlineCreateBuilder() {
    if (!canCreate && !canEdit) return null;

    return (ctx, item, index) {
      final form = item != null ? widget.editForm?.call(item.data) : widget.createForm?.call();
      if (form == null) return const SizedBox.shrink();

      return _TCrudInlineForm<T, K, F>(
        key: ValueKey(item?.key ?? 'create_form'),
        form: form,
        onSave: (ctx, f) => item != null ? handleEditInline(ctx, item.data, f) : handleCreateInline(ctx, f),
        onCancel: () => TTableScope.of(ctx).close(ctx),
      );
    };
  }
}
