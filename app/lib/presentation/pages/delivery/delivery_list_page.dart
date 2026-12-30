import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/money.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/errors/error_messages.dart';
import '../../l10n/app_message_l10n.dart';
import '../../../injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

// ─── Minimal in-page model ───────────────────────────────────────────────────

enum DeliveryStatus { newOrder, inTransit, delivered }

class _Delivery {
  final String id;
  final String orderNumber;
  final String customerName;
  final String address;
  final double amount;
  final DeliveryStatus status;
  final DateTime createdAt;

  const _Delivery({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.address,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  factory _Delivery.fromJson(Map<String, dynamic> j) {
    // The receipt, the customer and the sum are those of the sale.
    final sale = j['sale'] as Map<String, dynamic>? ?? const {};
    final customer = sale['customer'] as Map<String, dynamic>?;
    return _Delivery(
      id: j['id'] as String,
      orderNumber: (sale['receiptNo'] ?? j['orderNumber']) as String? ?? '#${j['id']}',
      customerName: (customer?['name'] ?? j['customerName']) as String? ?? '',
      address: j['address'] as String? ?? '',
      amount: ((sale['total'] ?? j['amount']) as num?)?.toDouble() ?? 0,
      status: _statusFromString(j['status'] as String? ?? ''),
      createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
    );
  }

  static DeliveryStatus _statusFromString(String s) {
    switch (s.toUpperCase()) {
      case 'IN_TRANSIT':
        return DeliveryStatus.inTransit;
      case 'DELIVERED':
        return DeliveryStatus.delivered;
      default:
        return DeliveryStatus.newOrder;
    }
  }
}

// ─── Cubit ───────────────────────────────────────────────────────────────────

abstract class _DeliveryListState {}

class _DeliveryListInitial extends _DeliveryListState {}

class _DeliveryListLoading extends _DeliveryListState {}

class _DeliveryListLoaded extends _DeliveryListState {
  final List<_Delivery> deliveries;
  _DeliveryListLoaded(this.deliveries);
}

class _DeliveryListError extends _DeliveryListState {
  final AppMessage message;
  _DeliveryListError(this.message);
}

class _DeliveryListCubit extends Cubit<_DeliveryListState> {
  final DioClient _client;
  final String storeId;

  _DeliveryListCubit(this._client, this.storeId) : super(_DeliveryListInitial());

  Future<void> load({String? status, DateTime? from, DateTime? to}) async {
    emit(_DeliveryListLoading());
    try {
      final resp = await _client.get(
        '/stores/$storeId/deliveries',
        queryParameters: {
          'status': status,
          // Deliberately NOT .toUtc(): deliveries.service.ts re-truncates `to`
          // with setHours(23,59,59,999) in SERVER-local time, so marking the
          // instant would move the boundary to ~05:00 of the chosen day on a
          // UTC host. Fix the server before converting these. Dead today —
          // no caller passes from/to.
          'from': from?.toIso8601String(),
          'to': to?.toIso8601String(),
        }..removeWhere((_, v) => v == null),
      );
      final raw = resp.data;
      List<dynamic> list;
      if (raw is List) {
        list = raw;
      } else if (raw is Map && raw['data'] is List) {
        list = raw['data'] as List;
      } else {
        list = [];
      }
      emit(_DeliveryListLoaded(list.map((e) => _Delivery.fromJson(e as Map<String, dynamic>)).toList()));
    } catch (e) {
      emit(_DeliveryListError(mapErrorToAppMessage(e)));
    }
  }
}

// ─── Page ────────────────────────────────────────────────────────────────────

class DeliveryListPage extends StatelessWidget {
  final String storeId;

  const DeliveryListPage({super.key, required this.storeId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _DeliveryListCubit(sl<DioClient>(), storeId)..load(),
      child: _DeliveryListView(storeId: storeId),
    );
  }
}

class _DeliveryListView extends StatefulWidget {
  final String storeId;
  const _DeliveryListView({required this.storeId});

  @override
  State<_DeliveryListView> createState() => _DeliveryListViewState();
}

class _DeliveryListViewState extends State<_DeliveryListView> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _tabStatuses = [null, 'NEW', 'IN_TRANSIT', 'DELIVERED'];

  List<String> _tabLabels(AppLocalizations l10n) => [
        l10n.all,
        l10n.deliveryListTabNew,
        l10n.deliveryDetailStepInTransit,
        l10n.deliveryListTabDelivered,
      ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabStatuses.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _reload(_tabStatuses[_tabController.index]);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _reload(String? status) {
    context.read<_DeliveryListCubit>().load(status: status);
  }

  String _formatPrice(double v) => '${formatMoney(v)} TJS';

  String _formatDate(DateTime d) => DateFormat('dd.MM.yy').format(d);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tabLabels = _tabLabels(l10n);
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: Text(l10n.deliveryListTitle, style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        foregroundColor: context.textPrimary,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: context.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 13),
          tabs: [for (final label in tabLabels) Tab(text: label)],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () async {
          final result = await context.push('/deliveries/create', extra: widget.storeId);
          if (result == true && context.mounted) {
            _reload(_tabStatuses[_tabController.index]);
          }
        },
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
      body: BlocBuilder<_DeliveryListCubit, _DeliveryListState>(
        builder: (context, state) {
          if (state is _DeliveryListLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is _DeliveryListError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.message.resolve(l10n), style: const TextStyle(color: AppColors.error)),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => _reload(_tabStatuses[_tabController.index]),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            );
          }
          if (state is _DeliveryListLoaded) {
            if (state.deliveries.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_shipping_outlined, size: 64, color: AppColors.disabled),
                    const SizedBox(height: AppConstants.spacingMd),
                    Text(l10n.deliveryListEmptyState,
                        style: TextStyle(fontFamily: 'Inter', color: context.textSecondary, fontSize: 16)),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async => _reload(_tabStatuses[_tabController.index]),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                itemCount: state.deliveries.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppConstants.spacingSm),
                itemBuilder: (ctx, i) => _DeliveryCard(
                  delivery: state.deliveries[i],
                  formatPrice: _formatPrice,
                  formatDate: _formatDate,
                  onTap: () => context.push(
                    '/deliveries/${state.deliveries[i].id}',
                    extra: {'storeId': widget.storeId, 'deliveryId': state.deliveries[i].id},
                  ),
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// ─── Card widget ─────────────────────────────────────────────────────────────

class _DeliveryCard extends StatelessWidget {
  final _Delivery delivery;
  final String Function(double) formatPrice;
  final String Function(DateTime) formatDate;
  final VoidCallback onTap;

  const _DeliveryCard({
    required this.delivery,
    required this.formatPrice,
    required this.formatDate,
    required this.onTap,
  });

  Color get _statusColor {
    switch (delivery.status) {
      case DeliveryStatus.newOrder:
        return AppColors.info;
      case DeliveryStatus.inTransit:
        return AppColors.warning;
      case DeliveryStatus.delivered:
        return AppColors.success;
    }
  }

  String _statusLabel(AppLocalizations l10n) {
    switch (delivery.status) {
      case DeliveryStatus.newOrder:
        return l10n.deliveryListStatusNew;
      case DeliveryStatus.inTransit:
        return l10n.deliveryDetailStepInTransit;
      case DeliveryStatus.delivered:
        return l10n.deliveryDetailStepDelivered;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          boxShadow: context.elevationMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(delivery.orderNumber,
                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 15)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppConstants.radiusRound),
                  ),
                  child: Text(_statusLabel(l10n),
                      style: TextStyle(
                          fontFamily: 'Inter', color: _statusColor, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Row(
              children: [
                Icon(Icons.person_outline, size: 14, color: context.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                    child: Text(delivery.customerName.isEmpty ? l10n.noCustomer : delivery.customerName,
                        style:
                            TextStyle(fontFamily: 'Inter', fontSize: 13, color: context.textSecondary))),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: context.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                    child: Text(delivery.address,
                        style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: context.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Row(
              children: [
                Text(formatPrice(delivery.amount),
                    style: const TextStyle(
                        fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.primary)),
                const Spacer(),
                Text(formatDate(delivery.createdAt),
                    style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: context.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
