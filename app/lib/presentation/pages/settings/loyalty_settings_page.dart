import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/router/route_names.dart';
import '../../blocs/loyalty/loyalty_settings_bloc.dart';
import '../../blocs/loyalty/loyalty_settings_event.dart';
import '../../blocs/loyalty/loyalty_settings_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class LoyaltySettingsPage extends StatefulWidget {
  final String storeId;
  const LoyaltySettingsPage({super.key, required this.storeId});

  @override
  State<LoyaltySettingsPage> createState() => _LoyaltySettingsPageState();
}

class _LoyaltySettingsPageState extends State<LoyaltySettingsPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isEnabled = false;
  final _amountCtrl = TextEditingController();
  final _pointsPerAmountCtrl = TextEditingController();
  final _pointValueCtrl = TextEditingController();
  final _welcomePointsCtrl = TextEditingController();
  final _birthdayDiscountCtrl = TextEditingController();
  final _pointsExpireDaysCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<LoyaltySettingsBloc>().add(
      LoyaltySettingsLoadRequested(widget.storeId),
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _pointsPerAmountCtrl.dispose();
    _pointValueCtrl.dispose();
    _welcomePointsCtrl.dispose();
    _birthdayDiscountCtrl.dispose();
    _pointsExpireDaysCtrl.dispose();
    super.dispose();
  }

  void _populate(Map<String, dynamic> settings) {
    _isEnabled = settings['isEnabled'] as bool? ?? false;
    _amountCtrl.text = settings['amountForPoints']?.toString() ?? '';
    _pointsPerAmountCtrl.text = settings['pointsPerAmount']?.toString() ?? '';
    _pointValueCtrl.text = settings['pointValue']?.toString() ?? '';
    _welcomePointsCtrl.text = settings['welcomePoints']?.toString() ?? '';
    _birthdayDiscountCtrl.text = settings['birthdayDiscount']?.toString() ?? '';
    _pointsExpireDaysCtrl.text = settings['pointsExpireDays']?.toString() ?? '';
    setState(() {});
  }

  // The backend (UpdateLoyaltySettingsDto) treats every one of these fields
  // as optional, so an empty field is a deliberate "no value" and is always
  // allowed through as null. What must be blocked is text that was actually
  // typed but doesn't parse, or parses outside the range the backend
  // enforces — previously that silently became `null` (via `tryParse`) with
  // no indication to the user which field was rejected.
  String? _validatePositiveDecimal(String? value) {
    final l10n = AppLocalizations.of(context)!;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = tryParseAmount(trimmed);
    if (parsed == null) return l10n.invalidFormatError;
    if (parsed <= 0) return l10n.invalidValue;
    return null;
  }

  String? _validateNonNegativeInt(String? value) {
    final l10n = AppLocalizations.of(context)!;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return l10n.invalidFormatError;
    if (parsed < 0) return l10n.invalidValue;
    return null;
  }

  // Backend UpdateLoyaltySettingsDto.pointsPerAmount is @IsInt() @Min(1) —
  // it previously used _validatePositiveDecimal (double, > 0), so a value
  // like "5.5" passed client-side validation and was sent as a double,
  // failing the save with a 400 the user couldn't make sense of (SPEC.md
  // audit finding, post-plan).
  String? _validatePositiveInt(String? value) {
    final l10n = AppLocalizations.of(context)!;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return l10n.invalidFormatError;
    if (parsed < 1) return l10n.invalidValue;
    return null;
  }

  String? _validateBirthdayDiscount(String? value) {
    final l10n = AppLocalizations.of(context)!;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = tryParseAmount(trimmed);
    if (parsed == null) return l10n.invalidFormatError;
    if (parsed < 0 || parsed > 100) return l10n.percentRangeError;
    return null;
  }

  String? _validatePointsExpireDays(String? value) {
    final l10n = AppLocalizations.of(context)!;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return l10n.invalidFormatError;
    if (parsed < 1) return l10n.invalidValue;
    return null;
  }

  void _onSave() {
    if (!_formKey.currentState!.validate()) return;
    final amountText = _amountCtrl.text.trim();
    final pointsPerAmountText = _pointsPerAmountCtrl.text.trim();
    final pointValueText = _pointValueCtrl.text.trim();
    final welcomePointsText = _welcomePointsCtrl.text.trim();
    final birthdayDiscountText = _birthdayDiscountCtrl.text.trim();
    final pointsExpireDaysText = _pointsExpireDaysCtrl.text.trim();
    context.read<LoyaltySettingsBloc>().add(
      LoyaltySettingsSaveRequested(widget.storeId, {
        'isEnabled': _isEnabled,
        'amountForPoints': amountText.isEmpty ? null : tryParseAmount(amountText)!,
        'pointsPerAmount': pointsPerAmountText.isEmpty
            ? null
            : int.parse(pointsPerAmountText),
        'pointValue': pointValueText.isEmpty
            ? null
            : tryParseAmount(pointValueText)!,
        'welcomePoints': welcomePointsText.isEmpty
            ? null
            : int.parse(welcomePointsText),
        'birthdayDiscount': birthdayDiscountText.isEmpty
            ? null
            : tryParseAmount(birthdayDiscountText)!,
        'pointsExpireDays': pointsExpireDaysText.isEmpty
            ? null
            : int.parse(pointsExpireDaysText),
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<LoyaltySettingsBloc, LoyaltySettingsState>(
      listener: (context, state) {
        if (state is LoyaltySettingsLoaded) {
          _populate(state.settings);
        }
        if (state is LoyaltySettingsSaved) {
          _populate(state.settings);
          AppSnackbar.success(context, l10n.snackSettingsSaved);
        }
        if (state is LoyaltySettingsError) {
          AppSnackbar.error(context, state.message.resolve(l10n));
        }
      },
      builder: (context, state) {
        final isLoading = state is LoyaltySettingsLoading;
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.loyaltySettingsTitle),
            backgroundColor: Theme.of(context).colorScheme.surface,
            elevation: 0,
            actions: [
              TextButton.icon(
                icon: const Icon(Icons.bar_chart_outlined),
                label: Text(l10n.loyaltySettingsAnalytics),
                onPressed: () => context.push(
                  RouteNames.loyaltyAnalytics,
                  extra: widget.storeId,
                ),
              ),
            ],
          ),
          body: isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Enable toggle
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusLg,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.loyaltySettingsActive,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Switch(
                                value: _isEnabled,
                                onChanged: (v) =>
                                    setState(() => _isEnabled = v),
                                activeThumbColor: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Accrual settings card
                        _buildSectionLabel(l10n.loyaltySettingsAccrualSection),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusLg,
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildTextField(
                                controller: _amountCtrl,
                                label: l10n.loyaltySettingsAmountForPointsLabel,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: _validatePositiveDecimal,
                              ),
                              const SizedBox(height: 12),
                              _buildTextField(
                                controller: _pointsPerAmountCtrl,
                                label: l10n.loyaltySettingsPointsPerAmountLabel,
                                keyboardType: TextInputType.number,
                                validator: _validatePositiveInt,
                              ),
                              const SizedBox(height: 12),
                              _buildTextField(
                                controller: _pointValueCtrl,
                                label: l10n.loyaltySettingsPointValueLabel,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: _validatePositiveDecimal,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Bonus settings card
                        _buildSectionLabel(l10n.loyaltySettingsBonusSection),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusLg,
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildTextField(
                                controller: _welcomePointsCtrl,
                                label: l10n.loyaltySettingsWelcomePointsLabel,
                                keyboardType: TextInputType.number,
                                validator: _validateNonNegativeInt,
                              ),
                              const SizedBox(height: 12),
                              _buildTextField(
                                controller: _birthdayDiscountCtrl,
                                label:
                                    l10n.loyaltySettingsBirthdayDiscountLabel,
                                hint: l10n.loyaltySettingsBirthdayDiscountHint,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: _validateBirthdayDiscount,
                              ),
                              const SizedBox(height: 12),
                              _buildTextField(
                                controller: _pointsExpireDaysCtrl,
                                label:
                                    l10n.loyaltySettingsPointsExpireDaysLabel,
                                hint: l10n.loyaltySettingsPointsExpireDaysHint,
                                keyboardType: TextInputType.number,
                                validator: _validatePointsExpireDays,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Save button
                        SizedBox(
                          width: double.infinity,
                          height: AppConstants.buttonHeight,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radiusLg,
                                ),
                              ),
                            ),
                            onPressed: isLoading ? null : _onSave,
                            child: Text(
                              l10n.save,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildSectionLabel(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
