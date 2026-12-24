// lib/widgets/technical_dropdown.dart
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Monochrome rounded dropdown field styled for IT Box technical forms and filters.
class TechnicalDropdown<T> extends StatelessWidget {
  final String? labelText;
  final String? hintText;
  final Widget? prefixIcon;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  final bool isExpanded;
  final EdgeInsetsGeometry? contentPadding;

  const TechnicalDropdown({
    super.key,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
    this.isExpanded = true,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    final dropdown = InputDecorator(
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: prefixIcon,
        contentPadding: contentPadding,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: isExpanded,
          isDense: true,
          elevation: 0,
          borderRadius: BorderRadius.circular(12),
          dropdownColor: p.card,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: p.textSecondary,
            size: 20,
          ),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: p.textPrimary,
          ),
          hint: hintText != null
              ? Text(
                  hintText!,
                  style: TextStyle(
                    color: p.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                )
              : null,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );

    if (validator == null) {
      return dropdown;
    }

    return FormField<T>(
      initialValue: value,
      validator: (_) => validator!(value),
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            dropdown,
            if (state.hasError && state.errorText != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 6),
                child: Text(
                  state.errorText!,
                  style: TextStyle(color: p.negative, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }
}
