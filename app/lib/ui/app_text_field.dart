import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';

/// A single text field, 52 tall: an optional [label] above, an outlined box
/// that turns green while focused and red on error.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.label,
    this.icon,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.onChanged,
    this.hasError = false,
    this.enabled = true,
    this.autofocus = false,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String placeholder;
  final String? label;
  final IconData? icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool hasError;
  final bool enabled;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.c(AppColors.textMuted);
    final focused = _focus.hasFocus;
    final outline = widget.hasError
        ? context.c(AppColors.negative)
        : focused
        ? context.c(AppColors.accent)
        : context.c(AppColors.field);

    final box = AnimatedContainer(
      duration: AppMotion.quick,
      curve: AppMotion.curve,
      height: 52,
      decoration: BoxDecoration(
        color: context.c(AppColors.card),
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(
          color: outline,
          width: focused || widget.hasError ? 1.5 : 1,
        ),
      ),
      child: CupertinoTextField(
        controller: widget.controller,
        focusNode: _focus,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        placeholder: widget.placeholder,
        placeholderStyle: AppText.body.copyWith(color: muted),
        style: AppText.body.copyWith(color: context.c(AppColors.textPrimary)),
        cursorColor: context.c(AppColors.accent),
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        autocorrect: false,
        enableSuggestions: false,
        inputFormatters: widget.inputFormatters,
        onSubmitted: widget.onSubmitted,
        onChanged: widget.onChanged,
        decoration: null,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.x4),
        prefix: widget.icon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: AppSpace.x4),
                child: Icon(
                  widget.icon,
                  size: 20,
                  color: focused ? context.c(AppColors.accent) : muted,
                ),
              ),
        clearButtonMode: OverlayVisibilityMode.editing,
      ),
    );

    final label = widget.label;
    if (label == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: AppText.label.copyWith(
            color: context.c(AppColors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpace.x2),
        box,
      ],
    );
  }
}
