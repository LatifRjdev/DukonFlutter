import 'package:flutter/material.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/utils/quantity_l10n.dart';
import '../../../domain/entities/receipt_template.dart';
import '../../../domain/entities/sale.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../l10n/payment_type_l10n.dart';

class ReceiptWidget extends StatelessWidget {
  final Sale sale;
  final String storeName;
  final ReceiptTemplate template;

  const ReceiptWidget({
    super.key,
    required this.sale,
    required this.storeName,
    this.template = const ReceiptTemplate(),
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: context.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Store name
          Text(
            template.header.isEmpty ? storeName : template.header,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: AppConstants.spacingXs),
          // Receipt number
          Text(
            '#${sale.receiptNo}',
            style: TextStyle(
              fontSize: 14,
              color: context.textSecondary,
              fontFamily: 'Inter',
            ),
          ),
          if (template.showDate) ...[
            const SizedBox(height: AppConstants.spacingXs),
            Text(
              Formatters.dateTime(sale.createdAt),
              style: TextStyle(
                fontSize: 13,
                color: context.textSecondary,
                fontFamily: 'Inter',
              ),
            ),
          ],
          if (template.showCashier && sale.staffName != null) ...[
            const SizedBox(height: AppConstants.spacingXs),
            Text(
              l10n.shiftsCashierLine(sale.staffName!),
              style: TextStyle(
                fontSize: 13,
                color: context.textSecondary,
                fontFamily: 'Inter',
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingMd),
          // Dashed divider
          _buildDashedDivider(context),
          const SizedBox(height: AppConstants.spacingSm),
          // Items header
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  l10n.product,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  l10n.receiptQtyAbbrev,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  l10n.amount,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm),
          // Items
          ...sale.items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            item.productName,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.textPrimary,
                              fontFamily: 'Inter',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            item.unit == 'PCS' ? formatQuantity(item.quantity) : '',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.textPrimary,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            Formatters.price(item.total),
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.textPrimary,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Anything but pieces says how much of what, and for how
                    // much each: "1,5 кг × 12,50 TJS".
                    if (item.unit != 'PCS')
                      Text(
                        l10n.quantityByPrice(
                          quantityWithUnit(item.quantity, item.unit, l10n),
                          Formatters.price(item.unitPrice),
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textSecondary,
                          fontFamily: 'Inter',
                        ),
                      ),
                  ],
                ),
              )),
          const SizedBox(height: AppConstants.spacingSm),
          _buildDashedDivider(context),
          const SizedBox(height: AppConstants.spacingSm),
          // Subtotal
          _buildTotalRow(context, l10n.subtotal, Formatters.price(sale.subtotal)),
          if (template.showDiscount && sale.discount > 0)
            _buildTotalRow(context, l10n.discount, '- ${Formatters.price(sale.discount)}'),
          const SizedBox(height: AppConstants.spacingXs),
          // Total
          _buildTotalRow(
            context,
            l10n.totalCaps,
            Formatters.price(sale.total),
            isBold: true,
            fontSize: 18,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          _buildDashedDivider(context),
          const SizedBox(height: AppConstants.spacingSm),
          // Payment info
          _buildTotalRow(context, l10n.payment, paymentTypeName(l10n, sale.paymentType)),
          _buildTotalRow(context, l10n.paidAmount, Formatters.price(sale.paidAmount)),
          if (sale.change > 0)
            _buildTotalRow(context, l10n.change, Formatters.price(sale.change)),
          if (sale.debtAmount > 0)
            _buildTotalRow(context, l10n.debtLabel, Formatters.price(sale.debtAmount)),
          const SizedBox(height: AppConstants.spacingMd),
          // Footer
          Text(
            template.footer.isEmpty
                ? l10n.receiptPreviewDefaultFooter
                : template.footer,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: context.textSecondary,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(
    BuildContext context,
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 14,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
              color: context.textPrimary,
              fontFamily: 'Inter',
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: context.textPrimary,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashedDivider(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        const dashWidth = 5.0;
        const dashSpace = 3.0;
        final dashCount =
            (constraints.constrainWidth() / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: context.border),
              ),
            );
          }),
        );
      },
    );
  }
}
