import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/colors/app_colors.dart';
import '../../core/dimensions/app_radius.dart';
import '../../core/dimensions/app_sizes.dart';
import '../../core/dimensions/app_spacing.dart';
import '../../core/typography/app_typography.dart';
import '../widgets/app_text.dart';
import 'focus_ring_border.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.validator,
    this.inputFormatters,
    this.maxLines = 1,
    this.minLines,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.semanticLabel,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final FormFieldValidator<String>? validator;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final int? minLines;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final bool enableSuggestions;
  final String? semanticLabel;

  bool get _hasError => errorText != null && errorText!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final field = Semantics(
      label: semanticLabel ?? label,
      textField: true,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        readOnly: readOnly,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        onTap: onTap,
        validator: validator,
        inputFormatters: inputFormatters,
        maxLines: obscureText ? 1 : maxLines,
        minLines: minLines,
        textCapitalization: textCapitalization,
        autocorrect: autocorrect,
        enableSuggestions: enableSuggestions,
        style: AppTypography.input.copyWith(
          color: enabled ? AppColors.textPrimary : AppColors.disabledText,
        ),
        cursorColor: AppColors.accent,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTypography.inputHint,
          errorText: errorText,
          prefixIcon: prefixIcon != null
              ? Padding(
                  padding: const EdgeInsets.only(left: 14, right: 10),
                  child: Icon(
                    prefixIcon,
                    size: AppSizes.inputIconSize,
                    color: _hasError ? AppColors.error : AppColors.iconMuted,
                  ),
                )
              : null,
          prefixIconConstraints: const BoxConstraints(minWidth: 0),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: enabled ? AppColors.surface : AppColors.surfaceMuted,
          contentPadding: EdgeInsets.symmetric(
            horizontal: prefixIcon != null ? AppSpacing.xxs : 14,
            vertical: 15,
          ),
          border: _border(AppColors.borderStrong),
          enabledBorder: _border(AppColors.borderStrong),
          focusedBorder: _border(
            AppColors.borderFocused,
            ring: AppColors.accent.withValues(alpha: 0.16),
          ),
          errorBorder: _border(AppColors.error),
          focusedErrorBorder: _border(
            AppColors.error,
            ring: AppColors.error.withValues(alpha: 0.14),
          ),
          disabledBorder: _border(AppColors.disabled),
        ),
      ),
    );

    if (label == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(label!, variant: AppTextVariant.label),
        const SizedBox(height: 7),
        field,
      ],
    );
  }

  FocusRingBorder _border(Color color, {Color ring = Colors.transparent}) {
    return FocusRingBorder(
      borderRadius: AppRadius.textField,
      borderSide: BorderSide(color: color),
      ringColor: ring,
    );
  }
}
