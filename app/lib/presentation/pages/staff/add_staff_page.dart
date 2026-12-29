import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_message.dart';
import '../../../domain/entities/staff_member.dart';
import '../../blocs/staff/staff_bloc.dart';
import '../../blocs/staff/staff_event.dart';
import '../../blocs/staff_form/staff_form_bloc.dart';
import '../../blocs/staff_form/staff_form_event.dart';
import '../../blocs/staff_form/staff_form_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/phone_input_field.dart';
import '../../widgets/staff/staff_invite_sheet.dart';

class AddStaffPage extends StatefulWidget {
  final String storeId;
  final StaffMember? staffMember;

  const AddStaffPage({super.key, required this.storeId, this.staffMember});

  @override
  State<AddStaffPage> createState() => _AddStaffPageState();
}

class _AddStaffPageState extends State<AddStaffPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _salaryController = TextEditingController();
  final _commissionController = TextEditingController();
  String _role = 'CASHIER';

  bool get _isEditing => widget.staffMember != null;

  List<(String, String)> _roleOptions(AppLocalizations l10n) => [
        ('ADMIN', l10n.adminRoleShort),
        ('CASHIER', l10n.cashier),
        ('WAREHOUSE', l10n.warehouse),
      ];

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      context.read<StaffFormBloc>().add(InitStaffForm(staffMember: widget.staffMember));
      final s = widget.staffMember!;
      _nameController.text = s.name;
      _phoneController.text = s.phone ?? '';
      _salaryController.text = s.salary == null ? '' : moneyInputText(s.salary!);
      _commissionController.text = s.commission?.toStringAsFixed(1) ?? '';
      _role = s.role;
    } else {
      context.read<StaffFormBloc>().add(const InitStaffForm());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _salaryController.dispose();
    _commissionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final data = <String, dynamic>{
      'name': _nameController.text.trim(),
      // They sign in with it, so it cannot be changed from here.
      if (!_isEditing) 'phone': '+992${_phoneController.text}',
      'role': _role,
      'salary': tryParseAmount(_salaryController.text),
      'commission': tryParseAmount(_commissionController.text),
    };

    context.read<StaffFormBloc>().add(SubmitStaffForm(
      storeId: widget.storeId,
      data: data,
    ));
  }

  Future<void> _onAdded(StaffMember member) async {
    final l10n = AppLocalizations.of(context)!;
    context.read<StaffBloc>().add(LoadStaff(storeId: widget.storeId));
    final invite = member.invite;
    if (invite != null) {
      await StaffInviteSheet.show(
        context,
        invite: invite,
        phone: member.phone ?? '',
      );
      if (!mounted) return;
    }
    if (member.invitePending && invite == null) {
      AppSnackbar.info(
        context,
        AppMessage.staffInviteUnavailable.resolve(l10n),
      );
    } else {
      AppSnackbar.success(context, l10n.employeeAdded);
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.editEmployee : l10n.addEmployee),
      ),
      body: BlocListener<StaffFormBloc, StaffFormState>(
        listener: (context, state) {
          if (state is StaffFormSuccess) {
            // AddStaffPage and StaffDetailPage share one StaffBloc instance.
            // When editing, popping back returns to StaffDetailPage, whose
            // BlocBuilder only renders for StaffDetailLoaded — dispatching
            // LoadStaff (the list reload) here clobbers that state with
            // StaffLoaded instead, leaving the detail screen permanently
            // blank. Refresh the detail record it's actually returning to;
            // only refresh the list when this was a create flow, which
            // returns to the list screen (found during the 2026-09-21
            // manual QA pass — same root cause class as the already-fixed
            // post-plan finding №1 for Debts/Customers/Suppliers).
            if (!_isEditing) {
              _onAdded(state.savedStaffMember!);
              return;
            }
            context.read<StaffBloc>().add(LoadStaffDetail(
                  storeId: widget.storeId,
                  id: widget.staffMember!.id,
                ));
            AppSnackbar.success(context, l10n.employeeUpdated);
            context.pop();
          } else if (state is StaffFormError) {
            AppSnackbar.error(context, state.errorMessage?.resolve(l10n) ?? l10n.error);
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _nameController,
                  label: l10n.staffFormNameLabel,
                  prefixIcon: Icons.person,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return l10n.enterName;
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingMd),
                if (_isEditing)
                  AppTextField(
                    controller: _phoneController,
                    label: l10n.phoneLabel,
                    prefixIcon: Icons.phone,
                    enabled: false,
                  )
                else
                  PhoneInputField(
                    controller: _phoneController,
                    validator: (v) {
                      if (v == null || v.length < 9) return l10n.phoneRequired;
                      return null;
                    },
                  ),
                const SizedBox(height: AppConstants.spacingMd),
                Text(l10n.role, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: AppConstants.spacingSm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: context.border),
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _role,
                      isExpanded: true,
                      items: _roleOptions(l10n).map((r) => DropdownMenuItem(
                        value: r.$1,
                        child: Text(r.$2),
                      )).toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _role = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                AppTextField(
                  controller: _salaryController,
                  label: l10n.baseSalaryTjs,
                  prefixIcon: Icons.attach_money,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v != null && v.isNotEmpty && tryParseAmount(v) == null) {
                      return l10n.invalidAmount;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingMd),
                AppTextField(
                  controller: _commissionController,
                  label: l10n.commissionPercentField,
                  prefixIcon: Icons.percent,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v != null && v.isNotEmpty) {
                      final val = tryParseAmount(v);
                      if (val == null) return l10n.invalidValue;
                      if (val < 0 || val > 100) return l10n.percentRangeError;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingXl),
                BlocBuilder<StaffFormBloc, StaffFormState>(
                  builder: (context, state) {
                    return AppButton(
                      text: l10n.save,
                      isLoading: state is StaffFormLoading,
                      onPressed: _submit,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
