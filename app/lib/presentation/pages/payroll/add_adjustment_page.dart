import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/payroll_entry.dart';
import '../../../domain/entities/payroll_period.dart';
import '../../blocs/payroll/payroll_bloc.dart';
import '../../blocs/payroll/payroll_event.dart';
import '../../blocs/payroll/payroll_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../widgets/common/app_text_field.dart';

class AddAdjustmentPage extends StatefulWidget {
  final String storeId;
  final String periodId;
  const AddAdjustmentPage({super.key, required this.storeId, required this.periodId});
  @override
  State<AddAdjustmentPage> createState() => _AddAdjustmentPageState();
}

class _AddAdjustmentPageState extends State<AddAdjustmentPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _type = 'BONUS';

  static const _everyone = '';

  /// A staff id, [_everyone], or null while nobody is chosen.
  String? _staffId;

  /// Those not paid yet; the server changes nothing for the others.
  List<PayrollEntry> _staff = const [];
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<PayrollBloc>();
    final state = bloc.state;
    if (state is PayrollPeriodDetailLoaded &&
        state.period.id == widget.periodId) {
      _staff = _unpaid(state.period);
    } else {
      bloc.add(LoadPayrollPeriod(
          storeId: widget.storeId, periodId: widget.periodId));
    }
  }

  static List<PayrollEntry> _unpaid(PayrollPeriod period) =>
      period.payrolls.where((entry) => !entry.isPaid).toList();

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final amount = tryParseAmount(_amountController.text);
    if (amount == null || amount <= 0) return;

    final data = <String, dynamic>{
      'type': _type,
      'amount': amount,
      'description': _descriptionController.text.trim(),
    };

    if (_staffId != _everyone) data['staffId'] = _staffId;

    _submitted = true;
    context.read<PayrollBloc>().add(AddAdjustment(
      storeId: widget.storeId,
      periodId: widget.periodId,
      data: data,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.payrollAdjustmentPageTitle)),
      body: BlocListener<PayrollBloc, PayrollState>(
        listener: (context, state) {
          if (state is PayrollPeriodDetailLoaded && !_submitted) {
            setState(() => _staff = _unpaid(state.period));
          } else if (state is PayrollPeriodDetailLoaded) {
            // The payroll reads the period anew while this one still closes.
            _submitted = false;
            AppSnackbar.success(context, AppLocalizations.of(context)!.snackAdjustmentAdded);
            context.pop();
          }
          if (state is PayrollError) {
            _submitted = false;
            AppSnackbar.error(context, state.message.resolve(l10n));
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppConstants.spacingLg),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.tune,
                        size: 48,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      Text(
                        l10n.payrollAddAdjustmentTooltip,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Text(
                        l10n.payrollAdjustmentInstructions,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.textSecondary, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLg),
                Text(
                  l10n.payrollAdjustmentTypeLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Row(
                  children: [
                    Expanded(
                      child: _TypeToggle(
                        label: l10n.bonus,
                        icon: Icons.add_circle_outline,
                        color: AppColors.success,
                        isSelected: _type == 'BONUS',
                        onTap: () => setState(() => _type = 'BONUS'),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingSm),
                    Expanded(
                      child: _TypeToggle(
                        label: l10n.payrollDeductionTypeLabel,
                        icon: Icons.remove_circle_outline,
                        color: AppColors.error,
                        isSelected: _type == 'DEDUCTION',
                        onTap: () => setState(() => _type = 'DEDUCTION'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingLg),
                DropdownButtonFormField<String>(
                  initialValue: _staffId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.unknownStaffLabel,
                    hintText: l10n.payrollAdjustmentStaffRequiredError,
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  items: [
                    for (final entry in _staff)
                      DropdownMenuItem(
                        value: entry.staffId,
                        child: Text(
                          entry.staffName.isEmpty
                              ? l10n.unknownStaffLabel
                              : entry.staffName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    DropdownMenuItem(
                      value: _everyone,
                      child: Text(l10n.payrollAdjustmentEveryoneOption),
                    ),
                  ],
                  onChanged: (value) => setState(() => _staffId = value),
                  validator: (value) => value == null
                      ? l10n.payrollAdjustmentStaffRequiredError
                      : null,
                ),
                const SizedBox(height: AppConstants.spacingMd),
                AppTextField(
                  controller: _amountController,
                  label: l10n.amountTjs,
                  prefixIcon: Icons.attach_money,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.amountRequired;
                    if (tryParseAmount(v) == null) return l10n.invalidAmount;
                    if (tryParseAmount(v)! <= 0) return l10n.payrollAdjustmentAmountMustBePositiveError;
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingMd),
                AppTextField(
                  controller: _descriptionController,
                  label: l10n.description,
                  prefixIcon: Icons.description_outlined,
                  maxLines: 3,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return l10n.payrollAdjustmentDescriptionRequiredError;
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingXl),
                BlocBuilder<PayrollBloc, PayrollState>(
                  builder: (context, state) {
                    return AppButton(
                      text: l10n.payrollAdjustmentSubmit,
                      icon: Icons.check,
                      isLoading: state is PayrollLoading,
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

class _TypeToggle extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeToggle({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animationFast,
        padding: const EdgeInsets.symmetric(
          vertical: AppConstants.spacingMd,
          horizontal: AppConstants.spacingSm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : context.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(
            color: isSelected ? color : context.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : AppColors.disabled, size: 28),
            const SizedBox(height: AppConstants.spacingXs),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : context.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
