import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/payment_field_config.dart';
import '../../core/app_strings.dart';
import '../../theme/app_radius.dart';
import 'product_autocomplete_field.dart';
import 'order_reference_picker.dart';

import 'package:test_flutter/widgets/common/safe_row.dart';
/// Builder ديناميكي — يولّد الحقل المناسب حسب PaymentFieldType
class DynamicFieldBuilder extends StatelessWidget {
  final PaymentFieldConfig config;
  final TextEditingController? controller;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final String? errorText;

  const DynamicFieldBuilder({
    super.key,
    required this.config,
    this.controller,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  ColorScheme _cs(BuildContext c) => Theme.of(c).colorScheme;

  @override
  Widget build(BuildContext context) {
    switch (config.type) {
      case PaymentFieldType.text:
        return _buildText(context);
      case PaymentFieldType.number:
        return _buildNumber(context);
      case PaymentFieldType.textarea:
        return _buildTextarea(context);
      case PaymentFieldType.dropdown:
        return _buildDropdown(context);
      case PaymentFieldType.autocomplete:
        return _buildAutocomplete(context);
      case PaymentFieldType.orderRef:
        return _buildOrderRef(context);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // TEXT
  // ═══════════════════════════════════════════════════════════
  Widget _buildText(BuildContext context) {
    return _wrapper(
      context,
      child: TextField(
        controller: controller,
        onChanged: (v) => onChanged(v),
        decoration: _decoration(
          context,
          hint: config.hint,
          icon: Icons.edit_outlined,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // NUMBER
  // ═══════════════════════════════════════════════════════════
  Widget _buildNumber(BuildContext context) {
    return _wrapper(
      context,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          if (config.max != null)
            LengthLimitingTextInputFormatter(config.max.toString().length),
        ],
        onChanged: (v) {
          final n = int.tryParse(v);
          if (config.min != null && n != null && n < config.min!) return;
          onChanged(v);
        },
        decoration: _decoration(
          context,
          hint: config.hint,
          icon: Icons.numbers_rounded,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TEXTAREA
  // ═══════════════════════════════════════════════════════════
  Widget _buildTextarea(BuildContext context) {
    return _wrapper(
      context,
      child: TextField(
        controller: controller,
        maxLines: 4,
        maxLength: 500,
        onChanged: (v) => onChanged(v),
        decoration: _decoration(
          context,
          hint: config.hint,
          icon: Icons.description_outlined,
        ).copyWith(counterText: ''),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // DROPDOWN
  // ═══════════════════════════════════════════════════════════
  Widget _buildDropdown(BuildContext context) {
    final cs = _cs(context);
    final options = config.options ?? [];
    final currentValue = (value?.toString().isNotEmpty == true)
        ? value.toString()
        : null;

    return _wrapper(
      context,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: errorText != null ? cs.error : cs.outlineVariant,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: currentValue,
            isExpanded: true,
            dropdownColor: cs.surface,
            hint: SafeRow(
              children: [
                Icon(
                  Icons.arrow_drop_down_circle_outlined,
                  color: cs.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Text(
                  config.hint ??
                      AppStrings.t('اختر...', 'Choose...', 'Choisir...'),
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ],
            ),
            items: options.map((opt) {
              return DropdownMenuItem<String>(
                value: opt,
                child: SafeRow(
                  children: [
                    const SizedBox(width: 6),
                    Text(
                      opt,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // AUTOCOMPLETE
  // ═══════════════════════════════════════════════════════════
  Widget _buildAutocomplete(BuildContext context) {
    return ProductAutocompleteField(
      endpoint: config.autocompleteEndpoint ?? '/api/products?search=',
      hint:
          config.hint ?? AppStrings.t('ابحث...', 'Search...', 'Rechercher...'),
      controller: controller,
      onSelected: onChanged,
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ORDER REF
  // ═══════════════════════════════════════════════════════════
  Widget _buildOrderRef(BuildContext context) {
    return OrderReferencePicker(
      orderTypeFilter: config.orderTypeFilter ?? 'delivery',
      hint:
          config.hint ??
          AppStrings.t('اختر الطلب...', 'Choose order...', 'Choisir...'),
      initialValue: value?.toString(),
      onSelected: onChanged,
    );
  }

  // ═══════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════
  Widget _wrapper(BuildContext context, {required Widget child}) {
    final cs = _cs(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: SafeRow(
            children: [
              Text(
                config.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              if (config.required) ...[
                const SizedBox(width: 4),
                Text(
                  '*',
                  style: TextStyle(
                    color: cs.error,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
        child,
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              errorText!,
              style: TextStyle(
                color: cs.error,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  InputDecoration _decoration(
    BuildContext context, {
    String? hint,
    IconData? icon,
  }) {
    final cs = _cs(context);
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon != null ? Icon(icon, size: 20) : null,
      filled: true,
      fillColor: cs.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      errorText: null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: cs.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(
          color: errorText != null ? cs.error : cs.outlineVariant,
          width: errorText != null ? 1.5 : 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: cs.primary, width: 1.5),
      ),
    );
  }
}
