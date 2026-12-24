import 'package:flutter/material.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../l10n/app_localizations.dart';
import '../common/app_button.dart';
import '../common/app_text_field.dart';

class PaymentForm extends StatefulWidget {
  final double maxAmount;
  final ValueChanged<({double amount, String method, String? notes})> onSubmit;

  const PaymentForm({super.key, required this.maxAmount, required this.onSubmit});

  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _method = 'CASH';

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final l10n = AppLocalizations.of(context)!;
    final amount = tryParseAmount(value ?? '');
    if (amount == null || amount <= 0) return l10n.invalidAmount;
    if (amount > widget.maxAmount) {
      return l10n.amountExceedsMax(widget.maxAmount.toStringAsFixed(2));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.acceptDebtPayment, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: AppConstants.spacingMd),
          Text(l10n.paymentFormMaxAmountLine(widget.maxAmount.toStringAsFixed(2)), style: TextStyle(color: context.textSecondary, fontSize: 13)),
          const SizedBox(height: AppConstants.spacingSm),
          AppTextField(
            controller: _amountController,
            label: l10n.amount,
            keyboardType: TextInputType.number,
            prefixIcon: Icons.attach_money,
            validator: _validateAmount,
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Row(
            children: ['CASH', 'CARD'].map((m) {
              final isSelected = m == _method;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _method = m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : context.surface,
                      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                      border: Border.all(color: isSelected ? AppColors.primary : context.textSecondary.withValues(alpha: 0.3)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      m == 'CASH' ? l10n.cash : l10n.card,
                      style: TextStyle(color: isSelected ? context.onPrimary : context.textPrimary, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          AppTextField(controller: _notesController, label: l10n.notes, maxLines: 2),
          const SizedBox(height: AppConstants.spacingLg),
          AppButton(
            text: l10n.acceptDebtPayment,
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              final amount = tryParseAmount(_amountController.text)!;
              widget.onSubmit((amount: amount, method: _method, notes: _notesController.text.isEmpty ? null : _notesController.text));
            },
          ),
        ],
      ),
    );
  }
}
