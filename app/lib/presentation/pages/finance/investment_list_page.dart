import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/router/route_names.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../../injection.dart';
import '../../blocs/investment/investment_bloc.dart';
import '../../blocs/investment/investment_event.dart';
import '../../blocs/investment/investment_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/list_end.dart';

class InvestmentListPage extends StatefulWidget {
  final String storeId;
  const InvestmentListPage({super.key, required this.storeId});
  @override
  State<InvestmentListPage> createState() => _InvestmentListPageState();
}

class _InvestmentListPageState extends State<InvestmentListPage> {
  String? _selectedStatus;

  String _formatPrice(double value) {
    return '${formatMoney(value)} TJS';
  }

  /// Built per-call rather than held in a `final` field: the field initializer
  /// runs before mount, where no [BuildContext] is available for lookup.
  List<(String?, String)> _statuses(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      (null, l10n.all),
      ('ACTIVE', l10n.investmentStatusActive),
      ('COMPLETED', l10n.investmentStatusCompleted),
      ('CANCELLED', l10n.investmentStatusCancelled),
    ];
  }

  void _loadInvestments(BuildContext context) {
    context.read<InvestmentBloc>().add(InvestmentListRequested(
      storeId: widget.storeId,
      status: _selectedStatus,
    ));
  }

  /// [extra] is the store for a new investment, or the one to change.
  Future<void> _openForm(BuildContext context, Object extra) async {
    final changed = await context.push(RouteNames.addInvestment, extra: extra);
    if (changed == true && context.mounted) _loadInvestments(context);
  }

  Color _statusColor(String status, BuildContext context) {
    switch (status) {
      case 'ACTIVE':
        return context.success;
      case 'COMPLETED':
        return Colors.blue;
      case 'CANCELLED':
        return context.danger;
      default:
        return context.textSecondary;
    }
  }

  String _statusLabel(BuildContext context, String status) {
    final l10n = AppLocalizations.of(context)!;
    switch (status) {
      case 'ACTIVE':
        return l10n.investmentStatusActive;
      case 'COMPLETED':
        return l10n.investmentStatusCompleted;
      case 'CANCELLED':
        return l10n.investmentStatusCancelled;
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<InvestmentBloc>()
        ..add(InvestmentListRequested(storeId: widget.storeId)),
      child: Builder(
        builder: (context) {
          final statuses = _statuses(context);
          return Scaffold(
            appBar: AppBar(
                title: Text(AppLocalizations.of(context)!.investments)),
            floatingActionButton: FloatingActionButton(
              backgroundColor: AppColors.primary,
              onPressed: () => _openForm(context, widget.storeId),
              child: const Icon(Icons.add, color: AppColors.onPrimary),
            ),
            body: Column(
              children: [
                SizedBox(
                  height: 50,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingMd,
                      vertical: AppConstants.spacingSm,
                    ),
                    itemCount: statuses.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final s = statuses[index];
                      final isSelected = s.$1 == _selectedStatus;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedStatus = s.$1);
                          _loadInvestments(context);
                        },
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          alignment: Alignment.center,
                          child: Chip(
                            label: Text(s.$2),
                            backgroundColor: isSelected
                                ? AppColors.primary
                                : context.surface,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.onPrimary
                                  : context.textSecondary,
                              fontSize: 13,
                            ),
                            side: BorderSide.none,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: BlocConsumer<InvestmentBloc, InvestmentState>(
                    listener: (context, state) {
                      final l10n = AppLocalizations.of(context)!;
                      if (state is InvestmentActionSuccess) {
                        AppSnackbar.success(context, state.message.resolve(l10n));
                        _loadInvestments(context);
                      }
                      if (state is InvestmentError) {
                        AppSnackbar.error(context, state.message.resolve(l10n));
                      }
                    },
                    builder: (context, state) {
                      if (state is InvestmentLoading) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (state is InvestmentLoaded) {
                        if (state.investments.isEmpty) {
                          return Stack(
                            children: [
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.trending_up,
                                        size: 64, color: AppColors.disabled),
                                    const SizedBox(height: AppConstants.spacingMd),
                                    Text(
                                        AppLocalizations.of(context)!
                                            .investmentEmptyState,
                                        style: TextStyle(
                                            color: context.textSecondary,
                                            fontSize: 16)),
                                  ],
                                ),
                              ),
                              if (state.isRefreshing)
                                const Positioned(
                                  top: 8,
                                  right: 8,
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child:
                                        CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                            ],
                          );
                        }
                        return Stack(
                          children: [
                            RefreshIndicator(
                              onRefresh: () async => _loadInvestments(context),
                              child: ListView.separated(
                            padding: const EdgeInsets.all(AppConstants.spacingMd),
                            itemCount: state.investments.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppConstants.spacingSm),
                            itemBuilder: (context, index) {
                              if (index == state.investments.length) {
                                return ListEnd(
                                  hasMore: state.hasMore,
                                  loadMoreFailed: state.loadMoreFailed,
                                  currentPage: state.currentPage,
                                  onLoadMore: () =>
                                      context.read<InvestmentBloc>().add(InvestmentLoadMore()),
                                );
                              }
                              final inv = state.investments[index];
                              return Material(
                                color: context.surface,
                                borderRadius: BorderRadius.circular(
                                    AppConstants.radiusMd),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                      AppConstants.radiusMd),
                                  onTap: () => _openForm(context, inv),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(inv.name,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 15)),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${inv.investorName} \u2022 ${DateFormat('dd.MM.yyyy').format(inv.startDate)}',
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: AppColors
                                                    .lightTextSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(_formatPrice(inv.amount),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15)),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: _statusColor(inv.status, context)
                                                .withValues(alpha: 0.15),
                                            borderRadius:
                                                BorderRadius.circular(AppConstants.radiusMd),
                                          ),
                                          child: Text(
                                            _statusLabel(context, inv.status),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  _statusColor(inv.status, context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                  ),
                                ),
                              );
                            },
                          ),
                            ),
                            if (state.isRefreshing)
                              const Positioned(
                                top: 8,
                                right: 8,
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
