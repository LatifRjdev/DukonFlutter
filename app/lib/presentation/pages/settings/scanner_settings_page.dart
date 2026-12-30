import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/scanner_settings.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class ScannerSettingsPage extends StatefulWidget {
  const ScannerSettingsPage({super.key});

  @override
  State<ScannerSettingsPage> createState() => _ScannerSettingsPageState();
}

class _ScannerSettingsPageState extends State<ScannerSettingsPage> {
  String _camera = 'back';
  bool _sound = true;
  bool _vibration = true;
  bool _autoAdd = false;
  Set<String> _formats = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await ScannerSettings.load();
    if (!mounted) return;
    setState(() {
      _camera = saved.camera;
      _sound = saved.sound;
      _vibration = saved.vibration;
      _autoAdd = saved.autoAdd;
      _formats = saved.formats;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ScannerSettings(
      camera: _camera,
      sound: _sound,
      vibration: _vibration,
      autoAdd: _autoAdd,
      formats: _formats,
    ).save();
    if (mounted) {
      setState(() => _saving = false);
      AppSnackbar.success(context, AppLocalizations.of(context)!.snackScannerSettingsSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: Text(l10n.scannerPageTitle),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l10n.save,
                    style: const TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Camera selection
                  Text(l10n.scannerCameraSectionLabel,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textSecondary)),
                  const SizedBox(height: 8),
                  RadioGroup<String>(
                    groupValue: _camera,
                    onChanged: (v) => setState(() => _camera = v!),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                      ),
                      child: Column(
                        children: [
                          RadioListTile<String>(
                            value: 'back',
                            title: Text(l10n.scannerBackCameraLabel,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w500)),
                            subtitle: Text(l10n.scannerBackCameraHint,
                                style: const TextStyle(fontSize: 12)),
                            secondary: Container(
                              width: 36, height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                              ),
                              child: const Icon(Icons.camera_rear_outlined,
                                  color: AppColors.primary, size: 18),
                            ),
                            activeColor: AppColors.primary,
                          ),
                          const Divider(height: 1, indent: 52),
                          RadioListTile<String>(
                            value: 'front',
                            title: Text(l10n.scannerFrontCameraLabel,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w500)),
                            subtitle: Text(l10n.scannerFrontCameraHint,
                                style: const TextStyle(fontSize: 12)),
                            secondary: Container(
                              width: 36, height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                              ),
                              child: const Icon(Icons.camera_front_outlined,
                                  color: AppColors.primary, size: 18),
                            ),
                            activeColor: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Behavior toggles
                  Text(l10n.scannerBehaviorSectionLabel,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    ),
                    child: Column(
                      children: [
                        _buildToggle(
                          Icons.volume_up_outlined,
                          l10n.scannerSoundLabel,
                          _sound,
                          (v) => setState(() => _sound = v),
                        ),
                        const Divider(height: 1, indent: 52),
                        _buildToggle(
                          Icons.vibration_outlined,
                          l10n.scannerVibrationLabel,
                          _vibration,
                          (v) => setState(() => _vibration = v),
                        ),
                        const Divider(height: 1, indent: 52),
                        _buildToggle(
                          Icons.add_shopping_cart_outlined,
                          l10n.scannerAutoAddToCartLabel,
                          _autoAdd,
                          (v) => setState(() => _autoAdd = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Barcode formats
                  Text(l10n.scannerFormatsSectionLabel,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    ),
                    child: Column(
                      children: ScannerSettings.allFormats.asMap().entries.map((entry) {
                        final format = entry.value;
                        final isLast = entry.key == ScannerSettings.allFormats.length - 1;
                        return Column(
                          children: [
                            CheckboxListTile(
                              value: _formats.contains(format),
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _formats.add(format);
                                  } else {
                                    _formats.remove(format);
                                  }
                                });
                              },
                              title: Text(format,
                                  style: const TextStyle(
                                      fontSize: 14, fontWeight: FontWeight.w500)),
                              activeColor: AppColors.primary,
                              controlAffinity: ListTileControlAffinity.trailing,
                              secondary: Container(
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                ),
                                child: const Icon(Icons.qr_code_outlined,
                                    color: AppColors.primary, size: 18),
                              ),
                            ),
                            if (!isLast) const Divider(height: 1, indent: 52),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    height: AppConstants.buttonHeight,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusLg)),
                      ),
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(l10n.scannerSaveSettingsButton,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildToggle(
      IconData icon, String title, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ),
          Switch(value: value, onChanged: onChanged, activeThumbColor: AppColors.primary),
        ],
      ),
    );
  }
}
