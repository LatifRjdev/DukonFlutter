import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/photo_url.dart';
import '../../../domain/entities/staff_member.dart';
import '../../blocs/staff/staff_bloc.dart';
import '../../blocs/staff/staff_event.dart';
import '../../blocs/staff/staff_state.dart';
import '../../blocs/shift/shift_bloc.dart';
import '../../blocs/shift/shift_event.dart';
import '../../blocs/shift/shift_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/shifts/shift_card.dart';
import '../../widgets/staff/staff_invite_card.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class StaffDetailPage extends StatefulWidget {
  final String storeId;
  final String staffId;
  const StaffDetailPage({super.key, required this.storeId, required this.staffId});
  @override
  State<StaffDetailPage> createState() => _StaffDetailPageState();
}

class _StaffDetailPageState extends State<StaffDetailPage> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<StaffBloc>().add(LoadStaffDetail(storeId: widget.storeId, id: widget.staffId));
    context.read<ShiftBloc>().add(LoadShifts(storeId: widget.storeId, staffId: widget.staffId));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _deleting = false;

  Future<void> _delete(StaffMember member) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await AppDialog.show(
      context,
      title: l10n.staffDeleteTitle,
      message: l10n.staffDeleteBody(member.name),
      confirmText: l10n.delete,
      isDanger: true,
    );
    if (confirmed != true || !mounted) return;
    _deleting = true;
    context
        .read<StaffBloc>()
        .add(DeleteStaff(storeId: widget.storeId, id: member.id));
  }

  void _onStaffState(BuildContext context, StaffState state) {
    if (state is StaffDeleted) context.pop();
    if (state is StaffError && _deleting) {
      _deleting = false;
      AppSnackbar.error(
          context, state.message.resolve(AppLocalizations.of(context)!));
      context
          .read<StaffBloc>()
          .add(LoadStaffDetail(storeId: widget.storeId, id: widget.staffId));
    }
  }

  String _roleLabel(String role) {
    final l10n = AppLocalizations.of(context)!;
    switch (role) {
      case 'OWNER':
        return l10n.owner;
      case 'ADMIN':
        return l10n.adminRoleShort;
      case 'CASHIER':
        return l10n.cashier;
      case 'WAREHOUSE':
        return l10n.warehouse;
      default:
        return role;
    }
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'OWNER':
        return AppColors.warning;
      case 'ADMIN':
        return AppColors.info;
      case 'CASHIER':
        return AppColors.success;
      case 'WAREHOUSE':
        return AppColors.warning;
      default:
        return context.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.employeeDetail),
        actions: [
          BlocBuilder<StaffBloc, StaffState>(
            builder: (context, state) {
              if (state is StaffDetailLoaded) {
                return IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: l10n.editEmployee,
                  onPressed: () => context.push(
                    '/staff/add',
                    extra: {
                      'storeId': widget.storeId,
                      'staffMember': state.staffMember,
                    },
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          BlocBuilder<StaffBloc, StaffState>(
            builder: (context, state) {
              // The server never lets the store go without its owner.
              if (state is! StaffDetailLoaded ||
                  state.staffMember.role == 'OWNER') {
                return const SizedBox.shrink();
              }
              return IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.staffDeleteAction,
                onPressed: () => _delete(state.staffMember),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<StaffBloc, StaffState>(
        listener: _onStaffState,
        builder: (context, state) {
          if (state is StaffLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is StaffError) {
            return Center(child: Text(state.message.resolve(l10n)));
          }
          if (state is StaffDetailLoaded) {
            final member = state.staffMember;
            final roleColor = _roleColor(member.role);
            return Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.spacingLg),
                  color: context.surface,
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: roleColor.withValues(alpha: 0.15),
                        backgroundImage: member.avatar != null ? NetworkImage(photoUrl(member.avatar!)) : null,
                        child: member.avatar == null
                            ? Text(
                                member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                                style: TextStyle(color: roleColor, fontWeight: FontWeight.bold, fontSize: 28),
                              )
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      Text(
                        member.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: roleColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                        ),
                        child: Text(
                          _roleLabel(member.role),
                          style: TextStyle(color: roleColor, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (member.phone != null) ...[
                        const SizedBox(height: AppConstants.spacingSm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.phone, size: 16, color: context.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              member.phone!,
                              style: TextStyle(fontSize: 14, color: context.textSecondary),
                            ),
                          ],
                        ),
                      ],
                      if (member.invitePending) ...[
                        const SizedBox(height: AppConstants.spacingMd),
                        StaffInviteCard(member: member),
                      ],
                      const SizedBox(height: AppConstants.spacingMd),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _InfoColumn(
                            label: l10n.baseSalary,
                            value: member.salary != null ? '${formatMoney(member.salary!)} TJS' : '-',
                          ),
                          _InfoColumn(
                            label: l10n.commission,
                            value: member.commission != null ? '${member.commission!.toStringAsFixed(1)}%' : '-',
                          ),
                          _InfoColumn(
                            label: l10n.staffStatusLabel,
                            value: member.isOnShift ? l10n.isOnShift : l10n.staffNotOnShiftStatusDetail,
                            valueColor: member.isOnShift ? AppColors.success : context.textSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: context.textSecondary,
                  indicatorColor: AppColors.primary,
                  tabs: [
                    Tab(text: l10n.shifts),
                    Tab(text: l10n.staffStatsTabLabel),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _ShiftsTab(storeId: widget.storeId, staffId: widget.staffId),
                      _StatsTab(member: member),
                    ],
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoColumn({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: valueColor ?? context.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: context.textSecondary)),
      ],
    );
  }
}

class _ShiftsTab extends StatelessWidget {
  final String storeId;
  final String staffId;
  const _ShiftsTab({required this.storeId, required this.staffId});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<ShiftBloc, ShiftState>(
      builder: (context, state) {
        if (state is ShiftLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is ShiftLoaded) {
          if (state.shifts.isEmpty) {
            return Center(
              child: Text(l10n.noShifts, style: TextStyle(color: context.textSecondary, fontSize: 16)),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            itemCount: state.shifts.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppConstants.spacingSm),
            itemBuilder: (context, index) {
              final shift = state.shifts[index];
              return ShiftCard(
                shift: shift,
                onTap: () => context.push('/z-report/$storeId/${shift.id}'),
              );
            },
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _StatsTab extends StatelessWidget {
  final dynamic member;
  const _StatsTab({required this.member});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        children: [
          _StatRow(label: l10n.staffTodaySalesLabel, value: '${formatMoney(member.todaySales ?? 0)} TJS'),
          Divider(height: 1, color: context.border),
          _StatRow(label: l10n.staffRegistrationDateLabel, value: '${member.createdAt.day.toString().padLeft(2, '0')}.${member.createdAt.month.toString().padLeft(2, '0')}.${member.createdAt.year}'),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppConstants.spacingMd),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: context.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
