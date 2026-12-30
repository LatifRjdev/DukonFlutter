import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/utils/phone_number.dart';
import '../../../l10n/app_localizations.dart';
import '../../l10n/app_message_l10n.dart';
import '../../l10n/phone_l10n.dart';

/// Adds a customer or a supplier by name and phone alone.
///
/// Stays open until [onSave] is through, so that nothing has to be typed again
/// when it fails.
class AddContactDialog extends StatefulWidget {
  final String title;
  final String nameLabel;
  final String? nameHint;
  final String confirmLabel;

  /// A supplier may be abroad. A customer's number has to be a Tajik one.
  final bool anyPhone;
  final Future<void> Function(Map<String, dynamic> data) onSave;

  const AddContactDialog({
    super.key,
    required this.title,
    required this.nameLabel,
    this.nameHint,
    required this.confirmLabel,
    this.anyPhone = false,
    required this.onSave,
  });

  @override
  State<AddContactDialog> createState() => _AddContactDialogState();
}

class _AddContactDialogState extends State<AddContactDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final typed = _phone.text.trim();
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onSave({
        'name': _name.text.trim(),
        if (typed.isNotEmpty) 'phone': normalizePhone(typed) ?? typed,
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = mapErrorToAppMessage(e).resolve(l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd));
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: widget.nameLabel,
                hintText: widget.nameHint,
                border: border,
              ),
              textCapitalization: TextCapitalization.words,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? l10n.enterName : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: InputDecoration(
                labelText: l10n.phoneLabel,
                hintText: '+992 XX XXX XXXX',
                border: border,
                errorMaxLines: 3,
              ),
              keyboardType: TextInputType.phone,
              validator: widget.anyPhone
                  ? null
                  : (value) => phoneFieldError(l10n, value),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
