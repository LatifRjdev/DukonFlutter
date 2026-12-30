import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/errors/app_message.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/errors/error_messages.dart';
import '../../l10n/app_message_l10n.dart';
import '../../../injection.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

// ─── Models ──────────────────────────────────────────────────────────────────

class _Sale {
  final String id;
  final String label;
  const _Sale({required this.id, required this.label});
  // Sales list responses (GET /stores/:storeId/sales) return the receipt
  // number as `receiptNo`, not `orderNumber` — that field doesn't exist on
  // the backend at all, so this always fell through to the raw-UUID
  // fallback (found during the 2026-09-21 manual QA pass, Section 14).
  factory _Sale.fromJson(Map<String, dynamic> j) {
    final total = (j['total'] as num?)?.toDouble();
    return _Sale(
      id: j['id'] as String,
      label: [
        j['receiptNo'] as String? ?? '#${j['id']}',
        ?(j['customer'] as Map<String, dynamic>?)?['name'] as String?,
        if (total != null) '${formatMoney(total)} TJS',
      ].join(' · '),
    );
  }
}

class _StaffMember {
  final String id;
  final String name;
  const _StaffMember({required this.id, required this.name});
  // Staff list responses (GET /stores/:storeId/staff) return a flat `name`
  // field, not `firstName`/`lastName` — neither of those exist on the
  // backend, so this always evaluated to an empty string, rendering blank
  // rows in the courier dropdown (found during the 2026-09-21 manual QA
  // pass, Section 14).
  factory _StaffMember.fromJson(Map<String, dynamic> j) => _StaffMember(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
      );
}

// ─── Cubit ───────────────────────────────────────────────────────────────────

abstract class _CreateState {}

class _CreateInitial extends _CreateState {}

class _CreateRefsLoading extends _CreateState {}

class _CreateRefsLoaded extends _CreateState {
  final List<_Sale> sales;
  final List<_StaffMember> staff;
  _CreateRefsLoaded({required this.sales, required this.staff});
}

class _CreateSubmitting extends _CreateState {
  final List<_Sale> sales;
  final List<_StaffMember> staff;
  _CreateSubmitting({required this.sales, required this.staff});
}

class _CreateSuccess extends _CreateState {}

class _CreateError extends _CreateState {
  final AppMessage message;
  final List<_Sale> sales;
  final List<_StaffMember> staff;
  _CreateError({required this.message, required this.sales, required this.staff});
}

class _CreateCubit extends Cubit<_CreateState> {
  final DioClient _client;
  final String storeId;

  _CreateCubit(this._client, this.storeId) : super(_CreateInitial());

  List<_Sale> _sales = [];
  List<_StaffMember> _staff = [];

  Future<void> loadRefs() async {
    emit(_CreateRefsLoading());
    try {
      final salesResp = await _client.get('/stores/$storeId/sales', queryParameters: {'limit': 50});
      final staffResp = await _client.get('/stores/$storeId/staff');

      List<dynamic> salesList;
      final raw = salesResp.data;
      if (raw is List) {
        salesList = raw;
      } else if (raw is Map && raw['data'] is List) {
        salesList = raw['data'] as List;
      } else {
        salesList = [];
      }

      List<dynamic> staffList;
      final rawS = staffResp.data;
      if (rawS is List) {
        staffList = rawS;
      } else if (rawS is Map && rawS['data'] is List) {
        staffList = rawS['data'] as List;
      } else {
        staffList = [];
      }

      _sales = salesList.map((e) => _Sale.fromJson(e as Map<String, dynamic>)).toList();
      _staff = staffList.map((e) => _StaffMember.fromJson(e as Map<String, dynamic>)).toList();
      emit(_CreateRefsLoaded(sales: _sales, staff: _staff));
    } catch (e) {
      emit(_CreateError(message: mapErrorToAppMessage(e), sales: _sales, staff: _staff));
    }
  }

  Future<void> submit({
    required String saleId,
    required String address,
    required String courierId,
    required String notes,
  }) async {
    emit(_CreateSubmitting(sales: _sales, staff: _staff));
    try {
      await _client.post(
        '/stores/$storeId/deliveries',
        data: {
          'saleId': saleId,
          'address': address,
          'courierId': courierId,
          if (notes.isNotEmpty) 'notes': notes,
        },
      );
      emit(_CreateSuccess());
    } catch (e) {
      emit(_CreateError(message: mapErrorToAppMessage(e), sales: _sales, staff: _staff));
    }
  }
}

// ─── Page ────────────────────────────────────────────────────────────────────

class CreateDeliveryPage extends StatelessWidget {
  final String storeId;

  const CreateDeliveryPage({super.key, required this.storeId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _CreateCubit(sl<DioClient>(), storeId)..loadRefs(),
      child: const _CreateView(),
    );
  }
}

class _CreateView extends StatefulWidget {
  const _CreateView();

  @override
  State<_CreateView> createState() => _CreateViewState();
}

class _CreateViewState extends State<_CreateView> {
  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _selectedSaleId;
  String? _selectedCourierId;

  @override
  void dispose() {
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit(List<_Sale> sales, List<_StaffMember> staff) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedSaleId == null) {
      AppSnackbar.info(context, AppLocalizations.of(context)!.snackSelectOrder);
      return;
    }
    if (_selectedCourierId == null) {
      AppSnackbar.info(context, AppLocalizations.of(context)!.snackSelectCourier);
      return;
    }
    context.read<_CreateCubit>().submit(
          saleId: _selectedSaleId!,
          address: _addressCtrl.text.trim(),
          courierId: _selectedCourierId!,
          notes: _notesCtrl.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<_CreateCubit, _CreateState>(
      listener: (context, state) {
        if (state is _CreateSuccess) {
          context.pop(true);
        }
        if (state is _CreateError) {
          AppSnackbar.error(
              context, state.message.resolve(AppLocalizations.of(context)!));
        }
      },
      child: Scaffold(
        backgroundColor: context.bg,
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.createDeliveryTitle,
              style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700)),
          backgroundColor: Colors.white,
          foregroundColor: context.textPrimary,
          elevation: 0,
        ),
        body: BlocBuilder<_CreateCubit, _CreateState>(
          builder: (context, state) {
            final l10n = AppLocalizations.of(context)!;
            if (state is _CreateRefsLoading || state is _CreateInitial) {
              return const Center(child: CircularProgressIndicator());
            }

            List<_Sale> sales = [];
            List<_StaffMember> staff = [];
            bool isSubmitting = false;

            if (state is _CreateRefsLoaded) {
              sales = state.sales;
              staff = state.staff;
            } else if (state is _CreateSubmitting) {
              sales = state.sales;
              staff = state.staff;
              isSubmitting = true;
            } else if (state is _CreateError) {
              sales = state.sales;
              staff = state.staff;
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sale dropdown
                    _FieldLabel(l10n.order),
                    const SizedBox(height: AppConstants.spacingXs),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                        border: Border.all(color: context.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedSaleId,
                          isExpanded: true,
                          hint: Text(l10n.snackSelectOrder,
                              style: TextStyle(color: context.textMuted)),
                          items: sales
                              .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.label, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (v) => setState(() => _selectedSaleId = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),

                    // Address
                    _FieldLabel(l10n.createDeliveryAddressLabel),
                    const SizedBox(height: AppConstants.spacingXs),
                    TextFormField(
                      controller: _addressCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        hintText: l10n.createDeliveryAddressHint,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                          borderSide: BorderSide(color: context.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                          borderSide: BorderSide(color: context.border),
                        ),
                      ),
                      maxLines: 2,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? l10n.createDeliveryAddressHint
                          : null,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),

                    // Courier dropdown
                    _FieldLabel(l10n.createDeliveryCourierLabel),
                    const SizedBox(height: AppConstants.spacingXs),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                        border: Border.all(color: context.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCourierId,
                          isExpanded: true,
                          hint: Text(l10n.snackSelectCourier,
                              style: TextStyle(color: context.textMuted)),
                          items: staff
                              .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (v) => setState(() => _selectedCourierId = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),

                    // Notes
                    _FieldLabel(l10n.createDeliveryNotesLabel),
                    const SizedBox(height: AppConstants.spacingXs),
                    TextFormField(
                      controller: _notesCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        hintText: l10n.createDeliveryNotesHint,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                          borderSide: BorderSide(color: context.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                          borderSide: BorderSide(color: context.border),
                        ),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: AppConstants.spacingXl),

                    // Save
                    SizedBox(
                      width: double.infinity,
                      height: AppConstants.buttonHeight,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : () => _submit(sales, staff),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusLg)),
                        ),
                        child: isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.onPrimary))
                            : Text(l10n.createDeliveryButton,
                                style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXl),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.textSecondary));
  }
}
