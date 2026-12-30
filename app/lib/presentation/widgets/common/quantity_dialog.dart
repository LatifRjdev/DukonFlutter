import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/quantity.dart';
import '../../../core/utils/quantity_l10n.dart';

/// Lets a quantity be typed instead of stepped to. Null when it was left alone.
Future<double?> askQuantity(
  BuildContext context, {
  required String product,
  required String unit,
  required double quantity,
  double? max,
}) =>
    showDialog<double>(
      context: context,
      builder: (_) => _QuantityDialog(
          product: product, unit: unit, quantity: quantity, max: max),
    );

class _QuantityDialog extends StatefulWidget {
  final String product;
  final String unit;
  final double quantity;
  final double? max;

  const _QuantityDialog({
    required this.product,
    required this.unit,
    required this.quantity,
    this.max,
  });

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final _controller = TextEditingController(
    text: formatQuantity(widget.quantity),
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    // The new weight replaces the old one at the first key.
    _controller.selection =
        TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _errorIn(String text) => quantityError(
      text, widget.unit, AppLocalizations.of(context)!,
      max: widget.max);

  void _save() {
    final value = tryParseQuantity(_controller.text, widget.unit);
    // A fraction of a piece is not an empty field: it has its own words.
    final empty = _controller.text.trim().isEmpty || value == 0;
    final error = empty
        ? AppLocalizations.of(context)!.enterQuantityHint
        : _errorIn(_controller.text);
    if (error == null) {
      Navigator.pop(context, value);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title:
          Text(widget.product, maxLines: 2, overflow: TextOverflow.ellipsis),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [quantityInputFormatter],
        decoration: InputDecoration(
          labelText: l10n.quantity,
          suffixText: unitName(widget.unit, l10n),
          errorText: _error,
          errorMaxLines: 2,
        ),
        onChanged: (text) => setState(
            () => _error = text.trim().isEmpty ? null : _errorIn(text)),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
