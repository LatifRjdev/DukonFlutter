import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/network_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../data/sync/sync_queue.dart';
import '../../../injection.dart';

class OfflineBanner extends StatefulWidget {
  const OfflineBanner({
    super.key,
    required this.onShowFailed,
    required this.child,
  });

  /// Opens the list of operations the server refused. The banner sits above
  /// the navigator, so it cannot open it by itself.
  final VoidCallback onShowFailed;

  /// The page below.
  final Widget child;

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  late final NetworkInfo _networkInfo;
  late final SyncEngine _syncEngine;
  late final SyncQueue _syncQueue;

  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<SyncStatus>? _syncStatusSub;

  bool _isOffline = false;
  SyncStatus _syncStatus = SyncStatus.idle;
  int _pendingCount = 0;
  int _failedCount = 0;

  @override
  void initState() {
    super.initState();
    _networkInfo = sl<NetworkInfo>();
    _syncEngine = sl<SyncEngine>();
    _syncQueue = sl<SyncQueue>();

    _checkInitialState();

    _connectivitySub = _networkInfo.onConnectivityChanged.listen((connected) {
      setState(() => _isOffline = !connected);
      if (connected) _refreshPendingCount();
    });

    _syncStatusSub = _syncEngine.syncStatus.listen((status) {
      setState(() => _syncStatus = status);
      if (status == SyncStatus.completed || status == SyncStatus.error) {
        _refreshPendingCount();
      }
    });
  }

  Future<void> _checkInitialState() async {
    final connected = await _networkInfo.isConnected;
    final count = await _syncQueue.pendingCount();
    final failed = await _syncQueue.failedCount();
    if (mounted) {
      setState(() {
        _isOffline = !connected;
        _pendingCount = count;
        _failedCount = failed;
      });
    }
  }

  Future<void> _refreshPendingCount() async {
    final count = await _syncQueue.pendingCount();
    final failed = await _syncQueue.failedCount();
    if (mounted) {
      setState(() {
        _pendingCount = count;
        _failedCount = failed;
      });
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _syncStatusSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _buildBanner(context);
    return Column(
      children: [
        if (banner == null)
          const SizedBox.shrink()
        else
          Semantics(container: true, explicitChildNodes: true, child: banner),
        Expanded(
          // The banner already keeps clear of the clock.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: banner != null,
            // A page hides from a screen reader what was drawn before it. Its own
            // container keeps that to the pages.
            child: Semantics(container: true, child: widget.child),
          ),
        ),
      ],
    );
  }

  Widget? _buildBanner(BuildContext context) {
    if (!_isOffline &&
        _syncStatus != SyncStatus.syncing &&
        _pendingCount == 0 &&
        _failedCount == 0) {
      return null;
    }

    final l10n = AppLocalizations.of(context)!;
    final Color bgColor;
    final String message;
    final IconData icon;

    if (_isOffline) {
      bgColor = AppColors.warning;
      icon = Icons.cloud_off;
      message = _pendingCount > 0
          ? l10n.offlineBannerQueuedMessage('$_pendingCount')
          : l10n.offlineBannerNoConnection;
    } else if (_syncStatus == SyncStatus.syncing) {
      bgColor = AppColors.info;
      icon = Icons.sync;
      message = l10n.offlineBannerSyncing;
    } else if (_failedCount > 0) {
      bgColor = AppColors.error;
      icon = Icons.sync_problem;
      message = l10n.offlineFailedOpsCount('$_failedCount');
    } else if (_syncStatus == SyncStatus.error) {
      bgColor = AppColors.error;
      icon = Icons.sync_problem;
      message = l10n.offlineBannerSyncErrorMessage('$_pendingCount');
    } else if (_pendingCount > 0) {
      bgColor = AppColors.warning;
      icon = Icons.sync_problem;
      message = l10n.offlineBannerPendingMessage('$_pendingCount');
    } else {
      return null;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusIcons,
      child: Material(
        color: bgColor,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (!_isOffline &&
                    _pendingCount + _failedCount > 0 &&
                    _syncStatus != SyncStatus.syncing) ...[
                  const SizedBox(width: 8),
                  Semantics(button: true, child: GestureDetector(
                    // Refused ones need a person: the screen says why.
                    onTap: () => _failedCount > 0
                        ? widget.onShowFailed()
                        : _syncEngine.processQueue(),
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      alignment: Alignment.center,
                      child: Text(
                        _failedCount > 0 ? l10n.offlineBannerShowFailed : l10n.retry,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                        ),
                      ),
                    ),
                  )),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
