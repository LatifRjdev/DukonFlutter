import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'app_text_field.dart';

/// Six-digit confirmation code. One field rather than six boxes, so that a code
/// copied from a letter can be pasted, spaces included.
class CodeField extends StatelessWidget {
  static const length = 6;

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  const CodeField({super.key, required this.controller, this.onChanged});

  @override
  Widget build(BuildContext context) => AppTextField(
        controller: controller,
        label: AppLocalizations.of(context)!.enterOtp,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(length),
        ],
        onChanged: onChanged,
      );
}
