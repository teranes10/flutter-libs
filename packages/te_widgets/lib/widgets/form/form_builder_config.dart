part of 'form_builder.dart';

/// Base class for creating structured forms.
abstract class TFormBase {
  /// The width of the form dialog/container.
  double get formWidth => 650;

  /// The title displayed on the form.
  String get formTitle => 'Add New Item';

  /// The text for the primary action button.
  String get formActionName => 'Add New Item';

  /// Whether the form state persists.
  bool get isFormPersistent => true;

  /// Whether to show a close button.
  bool get isFormCloseButton => true;

  /// Returns the list of fields in the form.
  List<TFormField> get fields => const [];

  /// Optional list of tabs for tabbed/sub-form layouts.
  List<TFormTab>? get tabs => null;

  /// Fires when [tabs] (or [fields]) change shape, e.g. a step appears or goes away: the builder rebuilds and reads them again.
  /// Null (the default) for a form whose sections never change.
  Listenable? get structureChanges => null;

  /// Default layout type for forms with sub-forms.
  ///
  /// Use [TFormType.horizontalStepper] or [TFormType.verticalStepper] when
  /// sections must be completed in order.
  TFormType? get defaultFormType => null;

  /// Layouts the user can switch between with the form type toggle.
  ///
  /// Defaults to the stepper layouts when [defaultFormType] is a stepper
  /// (so a sequential form stays sequential), otherwise to tabs/accordion.
  List<TFormType> get availableFormTypes => defaultFormType?.isStepper == true ? TFormType.stepperTypes : TFormType.freeTypes;

  /// Optional custom storage identifier for persisting form layout preference.
  String? get storageKey => null;

  /// Whether to persist form type selection across sessions.
  bool get persistFormType => true;

  /// Whether unsaved values are kept in local storage until Save or Cancel, so a closed form or a page refresh continues
  /// where it was left. Off by default; a form turning it on implements [toDraft] and [restoreDraft] and has a [draftKey].
  bool get persistDraft => false;

  /// Storage identifier of the draft. Make it unique to what is being edited (e.g. include the record id, and the user id
  /// when a browser can be shared).
  String? get draftKey => storageKey;

  /// The form's current values as JSON-encodable data (see [persistDraft]).
  Map<String, dynamic> toDraft() => const {};

  /// Puts the values of a [toDraft] back. Called before the fields are built. Throwing discards the draft.
  void restoreDraft(Map<String, dynamic> draft) {}

  /// Optional footer widget to display at the bottom of the form.
  ///
  /// Can be used to display additional information, warnings, summary statistics,
  /// or dynamic/computed values based on form field inputs.
  Widget? get footer => null;

  /// Optional list of fields rendered in the sidebar panel.
  ///
  /// When non-null, the form layout splits into a main area and a sidebar
  /// whose column span is controlled by [sidebarSize].
  /// On sm/md breakpoints (where [sidebarSize] span is 0) the sidebar fields
  /// are appended below the main fields in a single column.
  List<TFormField>? get sidebarFields => null;

  /// Controls the column span of the sidebar panel at each breakpoint.
  ///
  /// Defaults to `TGridSize(sm: 0, md: 0, lg: 4)` which means:
  /// - sm/md: no sidebar — sidebar fields fall below the main fields.
  /// - lg: sidebar occupies 4 columns, main fields occupy 8 columns.
  TGridSize get sidebarSize => const TGridSize(sm: 0, md: 0, lg: 4);

  // All field including sidebar fields and tabs
  List<TFormField> get allFields => [
        ...fields,
        if (sidebarFields != null) ...sidebarFields!,
        if (tabs != null)
          for (var tab in tabs!) ...[
            if (tab.input != null) ...tab.input!.allFields,
            if (tab.fields != null) ...tab.fields!,
            if (tab.sidebarFields != null) ...tab.sidebarFields!,
          ],
      ];

  /// Whether this form contains any sub-forms (e.g. tabs or nested form groups).
  bool get hasSubForms {
    if (tabs != null && tabs!.isNotEmpty) return true;
    return _checkHasSubForms(allFields);
  }

  bool _checkHasSubForms(List<TFormField> fieldsToCheck) {
    for (var field in fieldsToCheck) {
      if (field.isSubForm) return true;
      if (field._field is TFormBuilder) {
        final fb = field._field;
        if (fb.tabs != null && fb.tabs!.isNotEmpty) return true;
        if (fb.input != null && fb.input != this) return true;
      } else if (field._field is TItemsFormBuilder) {
        return true;
      }
    }
    return false;
  }

  /// Collects validation errors from all fields.
  List<String> get validationErrors => _validateFields(allFields);

  static List<String> _validateFields(List<TFormField> fieldsToValidate) {
    List<String> errorsList = [];

    for (var field in fieldsToValidate) {
      if (field._field is TInputValidationMixin) {
        final input = field._field as TInputValidationMixin;
        final errors = input.validateValue(field.prop?.value);
        if (errors.isNotEmpty) {
          errorsList.addAll(errors);
        }
      } else if (field._field is TItemsFormBuilder) {
        final items = field.prop?.value ?? [];
        if (items is List && items.isNotEmpty) {
          for (var i = 0; i < items.length; i++) {
            final item = items[i];
            if (item is TFormBase) {
              final errors = item.validationErrors.map((e) => 'Item ${i + 1}: $e');
              if (errors.isNotEmpty) {
                errorsList.addAll(errors);
              }
            }
          }
        }
      } else if (field._field is TFormBuilder) {
        final fb = field._field;
        if (fb.input != null) {
          errorsList.addAll(fb.input!.validationErrors);
        } else if (fb.fields != null) {
          errorsList.addAll(_validateFields(fb.fields!));
        } else if (fb.tabs != null) {
          for (var tab in fb.tabs!) {
            if (tab.input != null) {
              errorsList.addAll(tab.input!.validationErrors);
            } else if (tab.fields != null) {
              errorsList.addAll(_validateFields(tab.fields!));
            }
          }
        }
      }
    }

    return errorsList;
  }

  /// Returns true if there are no validation errors.
  bool get isValid => validationErrors.isEmpty;

  /// Returns true if any field value differs from its initial value.
  bool get isChanged => _getIsChanged(allFields);

  bool _getIsChanged(List<TFormField> fieldsToCheck) {
    for (var field in fieldsToCheck) {
      final prop = field.prop;
      if (prop != null && prop.value != prop.initialValue) {
        return true;
      }
      if (field._field is TFormBuilder) {
        final fb = field._field;
        if (fb.input != null && fb.input!.isChanged) {
          return true;
        } else if (fb.fields != null && _getIsChanged(fb.fields!)) {
          return true;
        } else if (fb.tabs != null) {
          for (var tab in fb.tabs!) {
            if (tab.input != null && tab.input!.isChanged) {
              return true;
            } else if (tab.fields != null && _getIsChanged(tab.fields!)) {
              return true;
            }
          }
        }
      } else if (field._field is TItemsFormBuilder) {
        final items = prop?.value;
        if (items is List) {
          for (var item in items) {
            if (item is TFormBase && item.isChanged) {
              return true;
            }
          }
        }
      }
    }
    return false;
  }

  /// Resets all fields to their initial values.
  void reset() => _resetFields(allFields);

  /// Saves current values of all properties as the baseline initial values.
  void saveBaseline() => _saveBaselineFields(allFields);

  void _saveBaselineFields(List<TFormField> fieldsToSave) {
    for (var field in fieldsToSave) {
      field.prop?.saveBaseline();
      if (field._field is TFormBuilder) {
        final fb = field._field;
        if (fb.input != null) {
          fb.input!.saveBaseline();
        } else if (fb.fields != null) {
          _saveBaselineFields(fb.fields!);
        } else if (fb.tabs != null) {
          for (var tab in fb.tabs!) {
            if (tab.input != null) {
              tab.input!.saveBaseline();
            } else if (tab.fields != null) {
              _saveBaselineFields(tab.fields!);
            }
          }
        }
      } else if (field._field is TItemsFormBuilder) {
        final items = field.prop?.value;
        if (items is List) {
          for (var item in items) {
            if (item is TFormBase) {
              item.saveBaseline();
            }
          }
        }
      }
    }
  }

  void _resetFields(List<TFormField> fieldsToReset) {
    for (var field in fieldsToReset) {
      field.prop?.reset();
      if (field._field is TFormBuilder) {
        final fb = field._field;
        if (fb.input != null) {
          fb.input!.reset();
        } else if (fb.fields != null) {
          _resetFields(fb.fields!);
        } else if (fb.tabs != null) {
          for (var tab in fb.tabs!) {
            if (tab.input != null) {
              tab.input!.reset();
            } else if (tab.fields != null) {
              _resetFields(tab.fields!);
            }
          }
        }
      }
    }
  }

  /// Hook called when any value changes.
  void onValueChanged() {}

  /// Hook called after the form has passed validation during submission/saving.
  ///
  /// Can be overridden to intercept saving, perform asynchronous confirmation
  /// (e.g. showing confirmation dialogs with [context]), or run custom pre-save logic.
  ///
  /// Return `true` to proceed with saving, or `false` to cancel/abort.
  /// Defaults to returning `true`.
  Future<bool> onSave(BuildContext context) async => true;

  /// Disposes all field properties.
  void dispose() => _disposeFields(allFields);

  void _disposeFields(List<TFormField> fieldsToDispose) {
    for (var field in fieldsToDispose) {
      field.prop?.dispose();
      if (field._field is TFormBuilder) {
        final fb = field._field;
        if (fb.input != null) {
          fb.input!.dispose();
        } else if (fb.fields != null) {
          _disposeFields(fb.fields!);
        } else if (fb.tabs != null) {
          for (var tab in fb.tabs!) {
            if (tab.input != null) {
              tab.input!.dispose();
            } else if (tab.fields != null) {
              _disposeFields(tab.fields!);
            }
          }
        }
      }
    }
  }
}
