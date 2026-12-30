import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/photo_url.dart';
import '../../../domain/entities/staff_member.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../../blocs/settings/settings_bloc.dart';
import '../../blocs/settings/settings_event.dart';
import '../../blocs/settings/settings_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../../injection.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _initialized = false;
  User? _user;

  // Role badge, resolved the same way as SettingsPage's (SPEC.md #13):
  // from already-loaded StoreBloc (store.ownerId) for owners, falling back
  // to a StaffRepository lookup for non-owners. Null while unresolved —
  // the badge is simply hidden rather than ever showing an incorrect role
  // (this page previously hardcoded it to "Владелец" for every user).
  String? _roleCode;
  bool _roleRequested = false;

  @override
  void initState() {
    super.initState();
    // SettingsBloc is a single app-wide instance, already loaded once at
    // app startup. Without a fresh dispatch here, this page's
    // BlocConsumer.listener (which both _loadRole and the pre-existing
    // name/email/phone population rely on) would only fire on the *next*
    // emission — and since the bloc is very likely already sitting on a
    // settled SettingsLoaded with no new emission forthcoming, the listener
    // would never run and the badge (and the form fields) would never
    // populate. Mirrors SettingsPage's own initState dispatch.
    context.read<SettingsBloc>().add(SettingsProfileRequested());
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadRole(String userId) async {
    if (_roleCode != null || _roleRequested) return;
    final storeState = context.read<StoreBloc>().state;
    final store = storeState is StoreLoaded ? storeState.selectedStore : null;
    if (store == null) return; // retried on the next SettingsLoaded emission

    if (store.ownerId == userId) {
      if (mounted) setState(() => _roleCode = 'OWNER');
      return;
    }

    _roleRequested = true;
    try {
      final result = await sl<StaffRepository>().getStaff(store.id);
      StaffMember? mine;
      for (final member in result.data) {
        if (member.userId == userId) {
          mine = member;
          break;
        }
      }
      if (mine != null && mounted) {
        setState(() => _roleCode = mine!.role);
      }
    } catch (_) {
      // Staff lookup unavailable (e.g. offline) — leave the badge
      // unresolved rather than guess.
    }
  }

  String _roleLabel(String role, AppLocalizations l10n) {
    switch (role.toUpperCase()) {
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

  String _recoveryEmailStatus(AppLocalizations l10n) {
    final email = _user?.email ?? '';
    if (email.isEmpty) return l10n.recoveryEmailMissing;
    return _user!.emailVerified ? email : l10n.recoveryEmailUnconfirmed(email);
  }

  Future<void> _openRecoveryEmail() async {
    final confirmed = await context.push<bool>(RouteNames.recoveryEmail);
    if (confirmed == true && mounted) {
      context.read<SettingsBloc>().add(SettingsProfileRequested());
    }
  }

  Future<void> _pickPhoto() async {
    final settings = context.read<SettingsBloc>();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 85,
    );
    if (picked != null) settings.add(SettingsPhotoPicked(picked.path));
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final fullName = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'.trim();
    context.read<SettingsBloc>().add(SettingsProfileUpdated(
      name: fullName.isEmpty ? null : fullName,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.surface,
      body: SafeArea(
        child: BlocConsumer<SettingsBloc, SettingsState>(
          listener: (context, state) {
            if (state is SettingsLoaded) {
              _loadRole(state.user.id);
              setState(() => _user = state.user);
              if (!_initialized) {
                _initialized = true;
                final parts = state.user.name.split(' ');
                _firstNameController.text = parts.isNotEmpty ? parts.first : '';
                _lastNameController.text = parts.length > 1 ? parts.sublist(1).join(' ') : '';
                _phoneController.text = state.user.phone;
              }
            }
            if (state is SettingsActionSuccess) {
              AppSnackbar.success(context, state.message.resolve(l10n));
              context.pop();
            }
            if (state is SettingsError) {
              AppSnackbar.error(context, state.message.resolve(l10n));
            }
          },
          builder: (context, state) {
            if (state is SettingsLoading && !_initialized) {
              return const Center(child: CircularProgressIndicator());
            }
            return Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                  child: Row(
                    children: [
                      IconButton(tooltip: l10n.back, icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
                      Text(l10n.profile,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      TextButton(
                        onPressed: _save,
                        child: Text(l10n.save,
                          style: const TextStyle(color: AppColors.primary, fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Avatar
                          Center(
                            child: Semantics(
                              button: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _pickPhoto,
                                child: Column(
                                  children: [
                                    CircleAvatar(
                                      radius: 40,
                                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                      backgroundImage: _user?.avatar != null
                                          ? NetworkImage(photoUrl(_user!.avatar!))
                                          : null,
                                      child: _user?.avatar == null
                                          ? const Icon(Icons.person, size: 40, color: AppColors.primary)
                                          : null,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(l10n.editProfileChangePhotoLabel,
                                      style: const TextStyle(fontSize: 13, color: AppColors.primary)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Name fields
                          _buildField(l10n.name, _firstNameController, validator: (v) {
                            if (v == null || v.isEmpty) return l10n.enterName;
                            return null;
                          }),
                          const SizedBox(height: 16),
                          _buildField(l10n.editProfileLastNameLabel, _lastNameController),
                          const SizedBox(height: 16),
                          _buildField(l10n.phoneLabel, _phoneController,
                            keyboardType: TextInputType.phone, enabled: false),
                          const SizedBox(height: 16),

                          // Role badge — hidden until the real role resolves
                          // rather than ever showing an incorrect one.
                          if (_roleCode != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.lock_outlined, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(_roleLabel(_roleCode!, l10n),
                                    style: const TextStyle(fontSize: 14, color: AppColors.primary, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // Security section
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(l10n.editProfileSecuritySectionLabel,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textSecondary)),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: context.bg,
                              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                            ),
                            child: Column(
                              children: [
                                ListTile(
                                  title: Text(l10n.changePassword,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                  trailing: Icon(Icons.chevron_right, color: context.textSecondary, size: 20),
                                  onTap: () => context.push('/settings/password'),
                                ),
                                ListTile(
                                  title: Text(l10n.recoveryEmailTitle,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                  subtitle: Text(_recoveryEmailStatus(l10n),
                                    style: TextStyle(fontSize: 13, color: context.textSecondary)),
                                  trailing: Icon(Icons.chevron_right, color: context.textSecondary, size: 20),
                                  onTap: _openRecoveryEmail,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Save button
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: state is SettingsLoading ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
                              ),
                              child: Text(
                                state is SettingsLoading ? l10n.savingEllipsis : l10n.editProfileSaveChangesButton,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, {
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool enabled = true,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: context.textSecondary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConstants.radiusMd)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          borderSide: BorderSide(color: context.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
