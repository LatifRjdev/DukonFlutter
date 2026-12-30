import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/phone_number.dart';
import '../../../domain/entities/investment.dart';
import '../../../injection.dart';
import '../../blocs/investment/investment_bloc.dart';
import '../../blocs/investment/investment_event.dart';
import '../../blocs/investment/investment_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../l10n/phone_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class AddInvestmentPage extends StatefulWidget {
  final String storeId;

  /// The investment to change, or null to add one.
  final Investment? investment;
  /// Optional clock for deterministic golden tests. Defaults to [DateTime.now].
  final DateTime Function()? now;
  const AddInvestmentPage({super.key, required this.storeId, this.investment, this.now});
  @override
  State<AddInvestmentPage> createState() => _AddInvestmentPageState();
}

class _AddInvestmentPageState extends State<AddInvestmentPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _returnAmountController = TextEditingController();
  final _investorNameController = TextEditingController();
  final _investorPhoneController = TextEditingController();
  late DateTime _startDate;
  DateTime? _endDate;
  String _status = 'ACTIVE';

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    final investment = widget.investment;
    _startDate = investment?.startDate ?? _now();
    if (investment == null) return;
    _endDate = investment.endDate;
    _status = investment.status;
    _nameController.text = investment.name;
    _descriptionController.text = investment.description ?? '';
    _amountController.text = moneyInputText(investment.amount);
    final returnAmount = investment.returnAmount;
    if (returnAmount != null) {
      _returnAmountController.text = moneyInputText(returnAmount);
    }
    _investorNameController.text = investment.investorName;
    _investorPhoneController.text = investment.investorPhone ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _returnAmountController.dispose();
    _investorNameController.dispose();
    _investorPhoneController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  // Takes an explicit BuildContext from a descendant of the BlocProvider
  // declared in build() below. Using the State's own `context` here would
  // throw ProviderNotFoundException, since that context sits *above* the
  // BlocProvider this widget creates — Provider lookups only search
  // ancestors, and a widget can't see a provider it declares in its own
  // subtree. That exception is thrown inside a gesture callback, so Flutter
  // swallows it silently (logged, no crash, no visible feedback) — the
  // button looked like it was doing nothing on every tap.
  void _submit(BuildContext ctx) {
    if (!_formKey.currentState!.validate()) return;
    final amount = tryParseAmount(_amountController.text);
    if (amount == null || amount <= 0) return;

    final returnAmount = tryParseAmount(_returnAmountController.text);

    final investment = widget.investment;
    final data = {
      'name': _nameController.text,
      'description': _descriptionController.text.isEmpty
          ? null
          : _descriptionController.text,
      'amount': amount,
      // Emptied in an investment that had one: null takes it away.
      if (returnAmount != null || investment != null)
        'returnAmount': returnAmount,
      'investorName': _investorNameController.text,
      'investorPhone': normalizePhone(_investorPhoneController.text),
      'startDate': _startDate.toUtc().toIso8601String(),
      if (_endDate != null) 'endDate': _endDate!.toUtc().toIso8601String(),
      if (investment != null) 'status': _status,
    };
    ctx.read<InvestmentBloc>().add(investment == null
        ? InvestmentCreateRequested(storeId: widget.storeId, data: data)
        : InvestmentUpdateRequested(
            storeId: widget.storeId, id: investment.id, data: data));
  }

  Future<void> _confirmDelete(BuildContext ctx, Investment investment) async {
    final l10n = AppLocalizations.of(ctx)!;
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.investmentDeleteTitle),
        content: Text(l10n.actionCannotBeUndone),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l10n.delete,
                style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !ctx.mounted) return;
    ctx.read<InvestmentBloc>().add(InvestmentDeleteRequested(
        storeId: widget.storeId, id: investment.id));
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocProvider(
      create: (_) => sl<InvestmentBloc>(),
      child: Builder(
        builder: (context) {
          return Scaffold(
            appBar: AppBar(
              title: Text(widget.investment == null
                  ? l10n.investmentAddPageTitle
                  : l10n.investmentEditPageTitle),
              actions: [
                if (widget.investment case final investment?)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: l10n.delete,
                    onPressed: () => _confirmDelete(context, investment),
                  ),
              ],
            ),
            body: BlocListener<InvestmentBloc, InvestmentState>(
              listener: (context, state) {
                if (state is InvestmentActionSuccess) {
                  AppSnackbar.success(context, state.message.resolve(l10n));
                  context.pop(true);
                }
                if (state is InvestmentError) {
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
                      AppTextField(
                        controller: _nameController,
                        label: l10n.myStoresNameLabel,
                        prefixIcon: Icons.label_outline,
                        validator: (v) {
                          if (v == null || v.isEmpty) return l10n.createStoreNameRequiredError;
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      AppTextField(
                        controller: _descriptionController,
                        label: l10n.description,
                        prefixIcon: Icons.description,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      AppTextField(
                        controller: _amountController,
                        label: l10n.investmentAmountLabel,
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.attach_money,
                        validator: (v) {
                          if (v == null || v.isEmpty) return l10n.amountRequired;
                          final amount = tryParseAmount(v);
                          if (amount == null) return l10n.invalidAmount;
                          if (amount <= 0) return l10n.amountMustBePositive;
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      AppTextField(
                        controller: _returnAmountController,
                        label: l10n.investmentReturnAmountLabel,
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.money,
                        validator: (v) =>
                            v == null || v.isEmpty || tryParseAmount(v) != null
                                ? null
                                : l10n.invalidAmount,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      AppTextField(
                        controller: _investorNameController,
                        label: l10n.investmentInvestorNameLabel,
                        prefixIcon: Icons.person_outline,
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return l10n.investmentInvestorNameRequiredError;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      AppTextField(
                        controller: _investorPhoneController,
                        label: l10n.investmentInvestorPhoneLabel,
                        keyboardType: TextInputType.phone,
                        prefixIcon: Icons.phone_outlined,
                        validator: (v) => phoneFieldError(l10n, v),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      Text(l10n.investmentStartDateLabel,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                      const SizedBox(height: AppConstants.spacingSm),
                      Semantics(
                        label: l10n.a11ySelectPeriod,
                        button: true,
                        child: GestureDetector(
                          onTap: _pickStartDate,
                          child: Container(
                            padding: const EdgeInsets.all(AppConstants.spacingMd),
                            decoration: BoxDecoration(
                              border: Border.all(color: context.border),
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusMd),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today,
                                    color: context.textSecondary,
                                    size: 20),
                                const SizedBox(width: AppConstants.spacingSm),
                                Text(_formatDate(_startDate),
                                    style: const TextStyle(fontSize: 16)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      Text(l10n.investmentEndDateLabel,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                      const SizedBox(height: AppConstants.spacingSm),
                      Semantics(
                        label: l10n.a11ySelectPeriod,
                        button: true,
                        child: GestureDetector(
                          onTap: _pickEndDate,
                          child: Container(
                            padding: const EdgeInsets.all(AppConstants.spacingMd),
                            decoration: BoxDecoration(
                              border: Border.all(color: context.border),
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusMd),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today,
                                    color: context.textSecondary,
                                    size: 20),
                                const SizedBox(width: AppConstants.spacingSm),
                                Text(
                                  _endDate != null
                                      ? _formatDate(_endDate!)
                                      : l10n.dateNotSelected,
                                  style: TextStyle(
                                      fontSize: 16,
                                      color: _endDate != null
                                          ? null
                                          : context.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (widget.investment != null) ...[
                        const SizedBox(height: AppConstants.spacingMd),
                        Text(l10n.investmentStatusLabel,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: AppConstants.spacingSm),
                        Wrap(
                          spacing: AppConstants.spacingSm,
                          children: [
                            for (final (value, label) in [
                              ('ACTIVE', l10n.investmentStatusActive),
                              ('COMPLETED', l10n.investmentStatusCompleted),
                              ('CANCELLED', l10n.investmentStatusCancelled),
                            ])
                              ChoiceChip(
                                label: Text(label),
                                selected: _status == value,
                                onSelected: (_) =>
                                    setState(() => _status = value),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppConstants.spacingXl),
                      BlocBuilder<InvestmentBloc, InvestmentState>(
                        builder: (context, state) {
                          return AppButton(
                            text: l10n.save,
                            isLoading: state is InvestmentLoading,
                            onPressed: () => _submit(context),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
