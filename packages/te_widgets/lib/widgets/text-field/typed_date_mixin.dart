import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// Typing for a date or date-time picker field: unless the field is read-only, its text is masked input ([TDateTimeInputFormatter]) that sets
/// the value once it is a complete, real date inside [firstTypedDate]..[lastTypedDate], and the picker opens from the calendar icon only.
mixin TTypedDateStateMixin<W extends StatefulWidget>
    on
        State<W>,
        TInputFieldStateMixin<W>,
        TFocusStateMixin<W>,
        TTextFieldStateMixin<W>,
        TInputValueStateMixin<DateTime, W>,
        TInputValidationStateMixin<DateTime, W> {
  TDateTimeFormatType get formatType;
  DateTime? get firstTypedDate;
  DateTime? get lastTypedDate;

  bool get typeable => !(widget as TTextFieldMixin).readOnly;

  /// Called when typing changed [currentValue].
  void onTyped(DateTime? value) {}

  String displayText(DateTime? value, String Function(DateTime) pickerFormat) {
    if (value == null) return '';
    return typeable ? formatType.format(value) : pickerFormat(value);
  }

  @override
  TextEditingController buildTextController() => typeable ? TDateTimeEditingController(formatType: formatType) : TextEditingController();

  bool get _blank => textController.text.isEmpty || textController.text == formatType.placeholder;

  String? get _typingError {
    if (!typeable || _blank) return null;
    final date = formatType.parse(textController.text);
    if (date == null) {
      return 'Enter a valid ${formatType == TDateTimeFormatType.date ? 'date' : 'date and time'} (${formatType.placeholder})';
    }
    // the limits are whole days, as in the calendar
    final day = DateUtils.dateOnly(date);
    final first = firstTypedDate, last = lastTypedDate;
    if (first != null && day.isBefore(DateUtils.dateOnly(first))) return 'Must be on or after ${TDateTimeFormatType.date.format(first)}';
    if (last != null && day.isAfter(DateUtils.dateOnly(last))) return 'Must be on or before ${TDateTimeFormatType.date.format(last)}';
    return null;
  }

  @override
  void onFocusChanged(bool hasFocus) {
    super.onFocusChanged(hasFocus);
    if (hasFocus || !typeable) return;
    if (_blank) textController.clear();
    final error = _typingError;
    if (error != null) errorsNotifier.value = [error];
  }

  Widget buildDateField({required Widget icon, required VoidCallback onClear, required VoidCallback onOpen}) {
    if (!typeable) return buildTextField(hasValue: currentValue != null, beforePreWidget: icon, onClear: onClear, onTap: onOpen);

    return buildTextField(
      keyboardType: TextInputType.number,
      inputFormatters: [TDateTimeInputFormatter(type: formatType)],
      placeholder: (widget as TTextFieldMixin).placeholder ?? formatType.placeholder,
      hasValue: !_blank,
      beforePreWidget: icon,
      onClear: () {
        onClear();
        errorsNotifier.value = [];
        setState(() {});
      },
      onValueChanged: (text) {
        final value = _typingError == null && !_blank ? formatType.parse(text) : null;
        notifyValueChanged(value);
        onTyped(value);
        setState(() {});
      },
    );
  }
}
