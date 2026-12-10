import 'package:flutter/services.dart';
import 'package:te_widgets/helpers/t_formatter.dart';

/// Several measurements typed in one field, e.g. "L × W × H": any non-number between values (a space, x, *, a comma) becomes [separator], at most
/// [count] values, each a plain decimal (one dot). Typing a separator after a value adds the next slot; backspace over a separator removes it
/// in one go. The caret stays at the end, as the text is rewritten on every edit.
///
/// Pair it with [parse] / [format] to move between the text and the values.
class DimensionsInputFormatter extends TextInputFormatter {
  DimensionsInputFormatter({this.count = 3, this.separator = defaultSeparator});

  static const defaultSeparator = ' × ';

  /// How many values the field takes.
  final int count;
  final String separator;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = normalise(newValue.text, count: count, separator: separator, deleting: newValue.text.length < oldValue.text.length);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }

  /// The canonical text for what was typed (see the class).
  static String normalise(String raw, {int count = 3, String separator = defaultSeparator, bool deleting = false}) {
    final values = <String>[];
    for (final part in raw.split(RegExp(r'[^0-9.]+'))) {
      if (part.isEmpty) continue;
      final dot = part.indexOf('.');
      values.add(dot < 0 ? part : '${part.substring(0, dot + 1)}${part.substring(dot + 1).replaceAll('.', '')}');
    }
    final kept = values.take(count).toList();
    final trailing = raw.isNotEmpty && RegExp(r'[^0-9.]$').hasMatch(raw);
    final more = trailing && !deleting && kept.isNotEmpty && kept.length < count;
    return kept.join(separator) + (more ? separator : '');
  }

  /// The values in [text], or null until exactly [count] are there.
  static List<double>? parse(String? text, {int count = 3}) {
    final v = RegExp(r'\d+(\.\d+)?|\.\d+').allMatches(text ?? '').map((m) => double.parse(m[0]!)).toList();
    return v.length == count ? v : null;
  }

  /// The text for [values] ("40 × 30 × 25"), or '' while any is missing.
  static String format(List<num?> values, {String separator = defaultSeparator}) =>
      values.any((v) => v == null) ? '' : values.map((v) => TFormatter.trimmed(v!)).join(separator);
}
