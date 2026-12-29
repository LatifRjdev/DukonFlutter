import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/network/network_info.dart';
import '../../../injection.dart';

/// Loads a screen again once the connection is back. What it showed meanwhile
/// was saved data, or an error.
mixin ReloadOnReconnect<T extends StatefulWidget> on State<T> {
  StreamSubscription<bool>? _connection;
  bool _wasOffline = false;

  void onReconnected();

  @override
  void initState() {
    super.initState();
    // Screens are also built on their own, in tests and previews.
    if (!sl.isRegistered<NetworkInfo>()) return;
    final network = sl<NetworkInfo>();
    network.isConnected.then((connected) => _wasOffline |= !connected);
    _connection = network.onConnectivityChanged.listen((connected) {
      if (!connected) {
        _wasOffline = true;
      } else if (_wasOffline) {
        _wasOffline = false;
        onReconnected();
      }
    });
  }

  @override
  void dispose() {
    _connection?.cancel();
    super.dispose();
  }
}
