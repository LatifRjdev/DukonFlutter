import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../blocs/expense/expense_bloc.dart';
import '../../blocs/expense/expense_event.dart';
import '../../blocs/expense/expense_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class AddExpensePage extends StatefulWidget {
  final String storeId;
  /// Optional clock for deterministic golden tests. Defaults to [DateTime.now].
  final DateTime Function()? now;
  const AddExpensePage({super.key, required this.storeId, this.now});
  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  String _category = 'OTHER';
  late DateTime _date;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _date = _now();
  }

  List<(String, String)> _categoryOptions(AppLocalizations l10n) => [
    ('PURCHASE', l10n.purchase),
    ('RENT', l10n.rent),
    ('SALARY', l10n.salary),
    ('UTILITIES', l10n.utilities),
    ('TRANSPORT', l10n.transport),
    ('MARKETING', l10n.marketing),
    ('OTHER', l10n.other),
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: _now(),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final amount = tryParseAmount(_amountController.text);
    if (amount == null || amount <= 0) return;

    context.read<ExpenseBloc>().add(ExpenseCreateRequested(
      storeId: widget.storeId,
      data: {
        'category': _category,
        'amount': amount,
        'description': _descriptionController.text.isEmpty ? null : _descriptionController.text,
        'notes': _notesController.text.isEmpty ? null : _notesController.text,
        'date': _date.toIso8601String(),
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.addExpense)),
      body: BlocListener<ExpenseBloc, ExpenseState>(
        listener: (context, state) {
          if (state is ExpenseActionSuccess) {
            AppSnackbar.success(context, state.message.resolve(l10n));
            context.pop();
          }
          if (state is ExpenseError) {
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
                Text(l10n.category, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: AppConstants.spacingSm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: context.border),
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _category,
                      isExpanded: true,
                      items: _categoryOptions(l10n).map((c) => DropdownMenuItem(
                        value: c.$1,
                        child: Text(c.$2),
                      )).toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _category = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                AppTextField(
                  controller: _amountController,
                  label: l10n.amount,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.attach_money,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.amountRequired;
                    if (tryParseAmount(v) == null) return l10n.invalidAmount;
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
                  controller: _notesController,
                  label: l10n.notes,
                  maxLines: 3,
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Semantics(
                  label: l10n.a11ySelectPeriod,
                  button: true,
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      decoration: BoxDecoration(
                        border: Border.all(color: context.border),
                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today, color: context.textSecondary, size: 20),
                          const SizedBox(width: AppConstants.spacingSm),
                          Text(
                            '${_date.day.toString().padLeft(2, '0')}.${_date.month.toString().padLeft(2, '0')}.${_date.year}',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXl),
                BlocBuilder<ExpenseBloc, ExpenseState>(
                  builder: (context, state) {
                    return AppButton(
                      text: l10n.save,
                      isLoading: state is ExpenseLoading,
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
