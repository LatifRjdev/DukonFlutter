import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/money.dart';
import '../../blocs/pos/checkout_bloc.dart';
import '../../blocs/pos/checkout_event.dart';
import '../../blocs/pos/checkout_state.dart';
import '../../blocs/pos/cart_bloc.dart';
import '../../blocs/pos/cart_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class CashPaymentPage extends StatefulWidget {
  const CashPaymentPage({super.key});

  @override
  State<CashPaymentPage> createState() => _CashPaymentPageState();
}

class _CashPaymentPageState extends State<CashPaymentPage> {
  final _receivedController = TextEditingController();
  double _receivedAmount = 0;

  String _formatPrice(double value) => '${formatMoney(value)} TJS';

  @override
  void dispose() {
    _receivedController.dispose();
    super.dispose();
  }

  void _onReceivedChanged(String value) {
    setState(() {
      _receivedAmount = parseMoneyInput(value);
    });
  }

  void _confirm(double total) {
    if (_receivedAmount < total) return;

    final storeState = context.read<StoreBloc>().state;
    final storeId = storeState is StoreLoaded
        ? storeState.selectedStore?.id ?? ''
        : '';

    context.read<CheckoutBloc>()
      ..add(CheckoutPaidAmountChanged(_receivedAmount))
      ..add(CheckoutProcessPayment(storeId: storeId));
  }

  void _quickAmount(double amount) {
    _receivedController.text = moneyInputText(amount);
    _onReceivedChanged(_receivedController.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Read here: inside the Scaffold the keyboard is already taken off.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return BlocListener<CheckoutBloc, CheckoutState>(
      listener: (context, state) {
        if (state.saleResult != null) {
          context.go('/pos/success', extra: {'sale': state.saleResult});
        }
        if (state.error != null) {
          AppSnackbar.error(context, state.error!.resolve(l10n));
        }
      },
      child: Scaffold(
        backgroundColor: context.surface,
        body: SafeArea(
          child: BlocBuilder<CartBloc, CartState>(
            builder: (context, cart) {
              final total = cart.total;
              final change = _receivedAmount - total;
              final isProcessing = context.watch<CheckoutBloc>().state.isProcessing;

              return Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: l10n.back,
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => context.pop(),
                        ),
                        Text(l10n.cashPaymentPageTitle,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Amount to pay card (teal light bg)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            decoration: BoxDecoration(
                              color: context.infoBg,
                              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                            ),
                            child: Column(
                              children: [
                                Text(l10n.cashPaymentAmountToPayLabel,
                                  style: TextStyle(fontSize: 14, color: context.textSecondary),),
                                const SizedBox(height: 8),
                                Text(_formatPrice(total),
                                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Received amount input
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(l10n.cashPaymentReceivedFromCustomerLabel,
                              style: TextStyle(fontSize: 14, color: context.textSecondary)),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _receivedController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                            ],
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: const TextStyle(fontSize: 24, color: AppColors.disabled),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                borderSide: BorderSide(color: context.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                borderSide: const BorderSide(color: AppColors.primary, width: 2),
                              ),
                              contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            onChanged: _onReceivedChanged,
                          ),
                          const SizedBox(height: 16),

                          // Quick amount chips
                          Row(
                            children: [
                              _quickChip(500, l10n),
                              const SizedBox(width: 8),
                              _quickChip(1000, l10n),
                              const SizedBox(width: 8),
                              _quickChip(2000, l10n),
                              const SizedBox(width: 8),
                              _quickChip(5000, l10n),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Semantics(
                                  label: l10n.a11yWithoutChange,
                                  button: true,
                                  child: GestureDetector(
                                    onTap: () => _quickAmount(total),
                                    child: Container(
                                      constraints: const BoxConstraints(minHeight: 44),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        border: Border.all(color: context.border),
                                        borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                                      ),
                                      child: Text(l10n.cashPaymentNoChangeButton,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Change card
                          if (_receivedAmount > 0 && !keyboardOpen)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              decoration: BoxDecoration(
                                color: change >= 0
                                    ? AppColors.success.withValues(alpha: 0.1)
                                    : AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                              ),
                              child: Column(
                                children: [
                                  Text(change >= 0 ? l10n.change : l10n.cashPaymentInsufficientLabel,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: change >= 0 ? AppColors.success : AppColors.error,
                                    )),
                                  const SizedBox(height: 8),
                                  Text(_formatPrice(change.abs()),
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w700,
                                      color: change >= 0 ? AppColors.success : AppColors.error,
                                    )),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // The keyboard covers the card above, and the cashier needs
                  // the change while typing.
                  if (_receivedAmount > 0 && keyboardOpen)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(change >= 0 ? l10n.change : l10n.cashPaymentInsufficientLabel,
                            style: TextStyle(
                              fontSize: 14,
                              color: change >= 0 ? AppColors.success : AppColors.error,
                            )),
                          Text(_formatPrice(change.abs()),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: change >= 0 ? AppColors.success : AppColors.error,
                            )),
                        ],
                      ),
                    ),

                  // Bottom button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: !isProcessing && _receivedAmount >= total
                            ? () => _confirm(total)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.disabled.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                        ),
                        child: Text(
                          isProcessing ? l10n.processing : l10n.cashPaymentCompleteButton,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _quickChip(double amount, AppLocalizations l10n) {
    return Expanded(
      child: Semantics(
        label: l10n.a11yQuickAmount(amount.toStringAsFixed(0)),
        button: true,
        child: GestureDetector(
          onTap: () => _quickAmount(amount),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: context.border),
              borderRadius: BorderRadius.circular(AppConstants.radiusXl),
            ),
            child: Text(amount.toStringAsFixed(0),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }
}
