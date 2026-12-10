import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// The unit at the end of a measurement field, for a text field's `postWidget`: shows the chosen unit, a tap lists them in a [TDropdown] (so it
/// follows the theme and glass like every other menu), the chosen one ticked.
///
/// ```dart
/// TTextField(
///   inputFormatters: [DecimalInputFormatter(decimals: 3), NumberRangeInputFormatter(min: 0)],
///   postWidget: TUnitDropdown<WeightUnit>(value: unit, units: WeightUnit.values, label: (u) => u.label, onChanged: (u) => ...),
/// )
/// ```
class TUnitDropdown<U> extends StatelessWidget {
  const TUnitDropdown({
    super.key,
    required this.value,
    required this.units,
    required this.label,
    required this.onChanged,
    this.enabled = true,
    this.placeholder = '—',
    this.semanticLabel = 'Unit',
  });

  final U? value;
  final List<U> units;
  final String Function(U unit) label;
  final ValueChanged<U> onChanged;
  final bool enabled;

  /// Shown while no unit is chosen.
  final String placeholder;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = enabled ? colors.primary : colors.onSurfaceVariant;
    return TDropdown(
      triggerMode: TDropdownTriggerMode.tap,
      enabled: enabled,
      items: [
        for (final u in units)
          TDropdownItem(
            text: label(u),
            icon: u == value ? HugeIcons.strokeRoundedTick02 : null,
            onTap: () {
              if (u != value) onChanged(u);
            },
          ),
      ],
      child: Semantics(
        button: true,
        label: '$semanticLabel: ${value == null ? placeholder : label(value as U)}',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Text(value == null ? placeholder : label(value as U), style: TextStyle(fontWeight: FontWeight.w600, color: color)),
              TIcon.raw(HugeIcons.strokeRoundedArrowDown01, size: 14, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
