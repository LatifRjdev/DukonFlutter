import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/network_info.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/exceptions.dart';
import '../../l10n/app_message_l10n.dart';
import '../../l10n/failed_operation_l10n.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../data/sync/sync_queue.dart';
import '../../../injection.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/settings/failed_operations_list.dart';
import 'package:dukonpro/l10n/app_localizations.dart';

class OfflineModePage extends StatefulWidget {
  const OfflineModePage({super.key});

  @override
  State<OfflineModePage> createState() => _OfflineModePageState();
}

class _OfflineModePageState extends State<OfflineModePage> {
  final _syncEngine = sl<SyncEngine>();
  final _syncQueue = sl<SyncQueue>();
  final _networkInfo = sl<NetworkInfo>();
  static const _keyAutoSync = 'offline_auto_sync';

  bool _autoSync = true;
  DateTime? _lastSync;
  int _pendingOps = 0;
  List<SyncQueueItem> _failedOps = [];
  bool _loading = true;
  bool _syncing = false;

  StreamSubscription<SyncStatus>? _syncStatusSub;

  @override
  void initState() {
    super.initState();
    _load();
    _syncStatusSub = _syncEngine.syncStatus.listen(_onSyncStatus);
  }

  @override
  void dispose() {
    _syncStatusSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    _autoSync = prefs.getBool(_keyAutoSync) ?? true;

    final lastSyncMs = prefs.getInt('last_sync_timestamp');
    if (lastSyncMs != null) {
      _lastSync = DateTime.fromMillisecondsSinceEpoch(lastSyncMs);
    }

    _pendingOps = await _syncQueue.pendingCount();
    _failedOps = await _syncQueue.getFailedItems();

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _refreshPendingCount() async {
    final count = await _syncQueue.pendingCount();
    final failed = await _syncQueue.getFailedItems();
    if (mounted) {
      setState(() {
        _pendingOps = count;
        _failedOps = failed;
      });
    }
  }

  Future<void> _retryFailed() async {
    await _syncQueue.retryFailed();
    await _refreshPendingCount();
    await _manualSync();
  }

  Future<void> _discardFailed(SyncQueueItem item) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.offlineFailedDiscardTitle),
        content: Text(l10n.offlineFailedDiscardBody(item.title(l10n))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete,
                style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _syncQueue.discard(item.id!);
    await _refreshPendingCount();
  }

  Future<void> _recordLastSync() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    await prefs.setInt('last_sync_timestamp', now.millisecondsSinceEpoch);
    if (mounted) setState(() => _lastSync = now);
  }

  void _onSyncStatus(SyncStatus status) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    switch (status) {
      case SyncStatus.syncing:
        setState(() => _syncing = true);
        break;
      case SyncStatus.completed:
        _refreshPendingCount();
        _recordLastSync();
        setState(() => _syncing = false);
        AppSnackbar.success(context, l10n.snackSyncCompleted);
        break;
      case SyncStatus.error:
        _refreshPendingCount();
        setState(() => _syncing = false);
        AppSnackbar.error(
          context,
          l10n.snackSyncError(l10n.offlineSyncErrorPartialDetail),
        );
        break;
      case SyncStatus.idle:
        setState(() => _syncing = false);
        break;
    }
  }

  Future<void> _manualSync() async {
    final connected = await _networkInfo.isConnected;
    if (!connected) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        AppSnackbar.error(context,
            mapErrorToAppMessage(const NetworkException()).resolve(l10n));
      }
      return;
    }
    try {
      await _syncEngine.processQueue();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        AppSnackbar.error(context, mapErrorToAppMessage(e).resolve(l10n));
      }
    }
  }

  Future<void> _saveAutoSync(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoSync, value);
    _syncEngine.autoSyncEnabled = value;
    if (mounted) setState(() => _autoSync = value);
  }

  void _confirmClearCache() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.offlineResetSyncStatusTitle),
        content: Text(l10n.offlineResetSyncStatusBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _clearCache();
            },
            child: Text(l10n.offlineResetSyncStatusConfirm,
                style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  // This does NOT wipe any local SQLite tables (products/categories/sales,
  // etc.) — those double as the offline-first read source and can hold
  // local writes not yet confirmed by the server (e.g. an offline sale or
  // product created while disconnected), so clearing them here would risk
  // real data loss or breaking offline reads. All this does — and all its
  // label promises — is discard the locally displayed "last synced at"
  // timestamp. The pending-ops count shown on this screen is a live read
  // from the real sync queue (SyncQueue.pendingCount()), not a local value
  // this button can honestly reset.
  Future<void> _clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('last_sync_timestamp');
      if (mounted) {
        setState(() { _lastSync = null; });
        AppSnackbar.success(context, AppLocalizations.of(context)!.snackSyncStatusReset);
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        AppSnackbar.error(context, mapErrorToAppMessage(e).resolve(l10n));
      }
    }
  }

  String _formatDate(DateTime dt) {
    return DateFormat('dd.MM.yyyy HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (statusColor, statusIcon, statusText) = _failedOps.isNotEmpty
        ? (
            AppColors.error,
            Icons.sync_problem,
            l10n.offlineFailedOpsCount(_failedOps.length.toString())
          )
        : _pendingOps > 0
            ? (
                AppColors.warning,
                Icons.cloud_upload_outlined,
                l10n.offlinePendingOpsCount(_pendingOps.toString())
              )
            : (
                AppColors.success,
                Icons.cloud_done_outlined,
                l10n.offlineAllSynced
              );
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: Text(l10n.settingsTileOfflineMode),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sync status card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: statusColor == AppColors.warning
                          ? context.warningBg
                          : statusColor.withValues(alpha: 0.08),
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusLg),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(statusIcon, color: statusColor, size: 24),
                            const SizedBox(width: 10),
                            Text(
                              statusText,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                        if (_lastSync != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            l10n.offlineLastSyncLabel(
                                _formatDate(_lastSync!)),
                            style: TextStyle(
                                fontSize: 12,
                                color: context.textSecondary),
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          Text(
                            l10n.offlineNeverSynced,
                            style: TextStyle(
                                fontSize: 12,
                                color: context.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (_failedOps.isNotEmpty) ...[
                    FailedOperationsList(
                      items: _failedOps,
                      onRetry: _syncing ? null : _retryFailed,
                      onDiscard: _discardFailed,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Manual sync button
                  SizedBox(
                    width: double.infinity,
                    height: AppConstants.buttonHeight,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusLg)),
                      ),
                      onPressed: _syncing ? null : _manualSync,
                      icon: _syncing
                          ? const SizedBox(
                              width: 16, height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.sync),
                      label: Text(
                        _syncing
                            ? l10n.offlineSyncingButton
                            : l10n.offlineSyncNowButton,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Settings
                  Text(l10n.settings,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusLg),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                            ),
                            child: const Icon(Icons.sync_outlined,
                                color: AppColors.primary, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.offlineAutoSyncLabel,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500)),
                                Text(l10n.offlineAutoSyncDescription,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: context.textSecondary)),
                              ],
                            ),
                          ),
                          Switch(
                            value: _autoSync,
                            onChanged: _saveAutoSync,
                            activeThumbColor: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Info
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.infoBg,
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusLg),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: AppColors.info, size: 18),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.offlineInfoBody,
                            style: TextStyle(
                                fontSize: 13,
                                color: context.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Clear cache
                  Text(l10n.offlineDataSectionLabel,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textSecondary)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: AppConstants.buttonHeight,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusLg)),
                      ),
                      onPressed: _confirmClearCache,
                      icon: const Icon(Icons.restart_alt),
                      label: Text(l10n.offlineResetSyncStatusButton,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}
