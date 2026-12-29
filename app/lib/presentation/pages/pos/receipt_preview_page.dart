import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/services/receipt_share_service.dart';
import '../../../core/services/thermal_printer_service.dart';
import '../../../domain/entities/receipt_template.dart';
import '../../../domain/entities/sale.dart';
import '../../../domain/repositories/receipt_template_repository.dart';
import '../../../injection.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/pos/receipt_widget.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class ReceiptPreviewPage extends StatefulWidget {
  final Sale sale;

  const ReceiptPreviewPage({super.key, required this.sale});

  @override
  State<ReceiptPreviewPage> createState() => _ReceiptPreviewPageState();
}

class _ReceiptPreviewPageState extends State<ReceiptPreviewPage> {
  Sale get sale => widget.sale;

  late final Future<ReceiptTemplate> _template =
      sl<ReceiptTemplateRepository>().current(sale.storeId);

  Future<void> _shareReceipt(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.read<StoreBloc>().state;
    final storeName = storeState is StoreLoaded && storeState.selectedStore != null
        ? storeState.selectedStore!.name
        : 'DukonPro';
    try {
      await sl<ReceiptShareService>().shareReceipt(
        sale: sale,
        storeName: storeName,
        l10n: l10n,
        cashierName: sale.staffName,
        template: await _template,
      );
    } catch (e) {
      if (!context.mounted) return;
      AppSnackbar.error(
          context, l10n.snackGenericError(mapErrorToAppMessage(e).resolve(l10n)));
    }
  }

  Future<void> _printReceipt(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.read<StoreBloc>().state;
    final storeName = storeState is StoreLoaded && storeState.selectedStore != null
        ? storeState.selectedStore!.name
        : 'DukonPro';
    final printerService = sl<ThermalPrinterService>();
    if (!printerService.isConnected) {
      AppSnackbar.error(context, AppLocalizations.of(context)!.snackPrinterNotConnected);
      return;
    }

    final success = await printerService.printReceipt(
      sale: sale,
      storeName: storeName,
      l10n: l10n,
      cashierName: sale.staffName,
      template: await _template,
    );

    if (!context.mounted) return;
    if (success) {
      AppSnackbar.success(context, AppLocalizations.of(context)!.snackReceiptPrinted);
    } else {
      AppSnackbar.error(context, AppLocalizations.of(context)!.snackPrintError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.read<StoreBloc>().state;
    final storeName = storeState is StoreLoaded && storeState.selectedStore != null
        ? storeState.selectedStore!.name
        : 'DukonPro';
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.receipt),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: l10n.a11yShare,
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _shareReceipt(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: FutureBuilder<ReceiptTemplate>(
                  future: _template,
                  builder: (_, snapshot) => ReceiptWidget(
                    sale: sale,
                    storeName: storeName,
                    template: snapshot.data ?? const ReceiptTemplate(),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      text: l10n.share,
                      icon: Icons.share_outlined,
                      type: AppButtonType.outlined,
                      onPressed: () => _shareReceipt(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      text: l10n.printLabel,
                      icon: Icons.print_outlined,
                      onPressed: () => _printReceipt(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
