import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/phone_number.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/errors/error_messages.dart';
import '../../../injection.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/store/store_bloc.dart';
import '../../blocs/store/store_event.dart';
import '../../blocs/store/store_state.dart';
import '../../l10n/app_message_l10n.dart';
import '../../l10n/phone_l10n.dart';
import '../../widgets/common/app_snackbar.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class MyStoresPage extends StatefulWidget {
  const MyStoresPage({super.key});

  @override
  State<MyStoresPage> createState() => _MyStoresPageState();
}

class _MyStoresPageState extends State<MyStoresPage> {
  final _dioClient = sl<DioClient>();
  List<Map<String, dynamic>> _stores = [];
  bool _loading = true;
  String? _error;

  /// Kept while the stores are loaded again, when the bloc knows of none.
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  Future<void> _loadStores() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _dioClient.get('/stores');
      final data = res.data;
      if (data is List) {
        setState(() => _stores = List<Map<String, dynamic>>.from(data));
      } else if (data is Map && data['data'] is List) {
        setState(
          () => _stores = List<Map<String, dynamic>>.from(data['data'] as List),
        );
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        setState(() => _error = mapErrorToAppMessage(e).resolve(l10n));
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  /// The server lets an administrator delete it too, but a shop is not theirs
  /// to close.
  bool _isMine(Map<String, dynamic> store) {
    final auth = context.read<AuthBloc>().state;
    return auth is AuthAuthenticated && auth.user.id == store['ownerId'];
  }

  Map<String, String> _categoryLabels(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return {
      'GROCERY': l10n.grocery,
      'CLOTHING': l10n.clothing,
      'ELECTRONICS': l10n.electronics,
      'HARDWARE': l10n.hardware,
      'PHARMACY': l10n.pharmacy,
      'OTHER': l10n.other,
    };
  }

  void _showStoreForm({Map<String, dynamic>? existing}) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?['name'] ?? '');
    final addressCtrl = TextEditingController(text: existing?['address'] ?? '');
    final phoneCtrl = TextEditingController(text: existing?['phone'] ?? '');
    String selectedCategory = existing?['category'] as String? ?? 'OTHER';
    final isEdit = existing != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isEdit
                      ? AppLocalizations.of(context)!.myStoresEditTitle
                      : AppLocalizations.of(context)!.myStoresAddTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.myStoresNameLabel,
                    border: const OutlineInputBorder(),
                  ),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppLocalizations.of(context)!.createStoreNameRequiredError
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.myStoresCategoryLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: _categoryLabels(context).entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => selectedCategory = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressCtrl,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.address,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneCtrl,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) =>
                      phoneFieldError(AppLocalizations.of(context)!, v),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.phoneLabel,
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 20),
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
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final success = await _saveStore(
                        id: existing?['id'] as String?,
                        name: nameCtrl.text.trim(),
                        category: selectedCategory,
                        address: addressCtrl.text.trim(),
                        phone: normalizePhone(phoneCtrl.text),
                      );
                      // Only close the sheet on success — on failure the user's
                      // input (and the error shown via snackbar) stays visible
                      // instead of being silently discarded (regression found
                      // during the 2026-09-08 manual QA pass).
                      if (success && ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(
                      isEdit
                          ? AppLocalizations.of(context)!.save
                          : AppLocalizations.of(context)!.create,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (isEdit && _isMine(existing)) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () async {
                        final deleted = await _deleteStore(existing);
                        if (deleted && ctx.mounted) Navigator.pop(ctx);
                      },
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.error),
                      child: Text(
                          AppLocalizations.of(context)!.myStoresDeleteAction),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _deleteStore(Map<String, dynamic> store) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.myStoresDeleteTitle),
        content: Text(l10n.myStoresDeleteBody(store['name'] as String? ?? '')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    try {
      await _dioClient.delete('/stores/${store['id']}');
      if (!mounted) return true;
      await _loadStores();
      if (!mounted) return true;
      context.read<StoreBloc>().add(StoreLoadRequested());
      return true;
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, mapErrorToAppMessage(e).resolve(l10n));
      }
      return false;
    }
  }

  Future<bool> _saveStore({
    String? id,
    required String name,
    required String category,
    required String address,
    required String? phone,
  }) async {
    try {
      final payload = {
        'name': name,
        'category': category,
        'address': address,
        'phone': phone,
      };
      if (id != null) {
        await _dioClient.put('/stores/$id', data: payload);
      } else {
        await _dioClient.post('/stores', data: payload);
      }
      if (!mounted) return true;
      await _loadStores();
      if (!mounted) return true;
      context.read<StoreBloc>().add(StoreLoadRequested());
      return true;
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        AppSnackbar.error(context, mapErrorToAppMessage(e).resolve(l10n));
      }
      return false;
    }
  }

  void _switchStore(String storeId, String storeName) {
    context.read<StoreBloc>().add(StoreSelected(storeId));
    AppSnackbar.success(
      context,
      AppLocalizations.of(context)!.snackStoreSelected(storeName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final storeState = context.watch<StoreBloc>().state;
    if (storeState is StoreLoaded) _selectedId = storeState.selectedStore?.id;

    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: Text(l10n.moreMyStores),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showStoreForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, style: const TextStyle(color: AppColors.error)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _loadStores,
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            )
          : _stores.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 64,
                    color: context.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.myStoresEmptyState,
                    style: TextStyle(
                      fontSize: 16,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showStoreForm(),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.myStoresAddTitle),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _stores.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final store = _stores[index];
                final id = store['id'] as String? ?? '';
                final name = store['name'] as String? ?? '';
                final address = store['address'] as String? ?? '';
                final isActive = id == _selectedId;

                return Semantics(
                  label: l10n.a11ySelectStore(name),
                  button: true,
                  child: GestureDetector(
                    onTap: () => _switchStore(id, name),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusLg,
                        ),
                        border: isActive
                            ? Border.all(color: AppColors.primary, width: 2)
                            : Border.all(color: context.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primary.withValues(alpha: 0.12)
                                  : context.bg,
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusMd,
                              ),
                            ),
                            child: Icon(
                              Icons.storefront_outlined,
                              color: isActive
                                  ? AppColors.primary
                                  : context.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (isActive) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppConstants.radiusSm,
                                          ),
                                        ),
                                        child: Text(
                                          l10n.myStoresActiveStatus,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (address.isNotEmpty)
                                  Text(
                                    address,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.a11yEditStore,
                            icon: Icon(
                              Icons.edit_outlined,
                              color: context.textSecondary,
                              size: 18,
                            ),
                            onPressed: () => _showStoreForm(existing: store),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
