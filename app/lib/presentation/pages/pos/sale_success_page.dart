import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/router/home_tab.dart';
import '../../../core/network/dio_client.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/receipt_template_repository.dart';
import '../../../core/services/thermal_printer_service.dart';
import '../../../injection.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/pos/cart_bloc.dart';
import '../../blocs/pos/cart_event.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class SaleSuccessPage extends StatefulWidget {
  final Sale sale;

  const SaleSuccessPage({super.key, required this.sale});

  @override
  State<SaleSuccessPage> createState() => _SaleSuccessPageState();
}

class _SaleSuccessPageState extends State<SaleSuccessPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  String _formatPrice(double value) => '${formatMoney(value)} TJS';

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      // Intentionally slower than AppConstants.motionSlow (400ms) —
      // elastic success reveal benefits from extended playback.
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.elasticOut,
    );
    _animController.forward();

    // The sale already succeeded by the time this page is reached (all
    // payment paths — cash, card, credit — navigate here only after
    // CheckoutProcessPayment resolves). Clear the cart immediately so a
    // stale cart can never be resubmitted; fired once here rather than on
    // "Новая продажа" so there's no window where the old items linger.
    context.read<CartBloc>().add(CartCleared());
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _printReceipt() async {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.read<StoreBloc>().state;
    final storeName = storeState is StoreLoaded && storeState.selectedStore != null
        ? storeState.selectedStore!.name
        : 'DukonPro';

    final printerService = sl<ThermalPrinterService>();
    if (!printerService.isConnected) {
      if (!mounted) return;
      AppSnackbar.error(context, AppLocalizations.of(context)!.snackPrinterNotConnected);
      return;
    }

    // Whoever is signed in has just made this sale.
    final auth = context.read<AuthBloc>().state;
    final template = await sl<ReceiptTemplateRepository>()
        .current(widget.sale.storeId);
    final success = await printerService.printReceipt(
      sale: widget.sale,
      storeName: storeName,
      l10n: l10n,
      cashierName: widget.sale.staffName ??
          (auth is AuthAuthenticated ? auth.user.name : null),
      template: template,
    );

    if (!mounted) return;
    if (success) {
      AppSnackbar.success(context, AppLocalizations.of(context)!.snackReceiptPrinted);
    } else {
      AppSnackbar.error(context, AppLocalizations.of(context)!.snackPrintError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: context.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              // Green checkmark circle
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: context.success,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check, size: 48, color: context.onSuccess),
                ),
              ),
              const SizedBox(height: 24),
              Text(l10n.saleSuccessTitle,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(_formatPrice(sale.total),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
              if (sale.change > 0) ...[
                const SizedBox(height: 8),
                Text(l10n.saleSuccessChangeLine(_formatPrice(sale.change)),
                  style: TextStyle(fontSize: 16, color: context.textSecondary)),
              ],
              const Spacer(),

              // 3 buttons at bottom
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _printReceipt,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                  ),
                  icon: const Icon(Icons.print_outlined, size: 20),
                  label: Text(l10n.printReceiptButton,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {
                    _showShareOptions(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                  ),
                  icon: const Icon(Icons.send_outlined, size: 20),
                  label: Text(l10n.saleSuccessSendToTelegramButton,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => context.go('/home', extra: HomeTab.till()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: context.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                  ),
                  child: Text(l10n.newSale,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showShareOptions(BuildContext context) {
    final sale = widget.sale;
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.telegram, color: Colors.blue),
              title: const Text('Telegram'),
              onTap: () {
                Navigator.pop(context);
                _sendTelegram(sale);
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.green),
              title: const Text('WhatsApp'),
              onTap: () {
                Navigator.pop(context);
                Share.share(l10n.saleSuccessReceiptShareTextWhatsapp(
                    sale.receiptNo, sale.total.toStringAsFixed(2)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.sms_outlined),
              title: const Text('SMS'),
              onTap: () {
                Navigator.pop(context);
                Share.share(l10n.saleSuccessReceiptShareTextSms(
                    sale.receiptNo, sale.total.toStringAsFixed(2)));
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendTelegram(Sale sale) async {
    try {
      final dio = sl<DioClient>();
      final response = await dio.post(
          '/stores/${sale.storeId}/telegram/send-receipt',
          data: {'saleId': sale.id});
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final answer = response.data;
      if (answer is! Map || answer['sent'] != false) {
        AppSnackbar.success(context, l10n.snackReceiptSentToTelegram);
        return;
      }
      AppSnackbar.error(
        context,
        switch (answer['reason']) {
          'BOT_DISABLED' => l10n.snackTelegramBotDisabled,
          'CUSTOMER_NOT_LINKED' => l10n.snackTelegramCustomerNotLinked,
          _ => l10n.snackTelegramSendFailed,
        },
      );
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(context, AppLocalizations.of(context)!.snackTelegramSendFailed);
      }
    }
  }
}
