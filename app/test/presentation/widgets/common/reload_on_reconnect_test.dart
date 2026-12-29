import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/widgets/common/reload_on_reconnect.dart';

class _Network implements NetworkInfo {
  _Network({required this.connected});
  bool connected;
  final changes = StreamController<bool>.broadcast();
  @override
  Future<bool> get isConnected async => connected;
  @override
  Stream<bool> get onConnectivityChanged => changes.stream;
}

class _Screen extends StatefulWidget {
  const _Screen(this.onReload);
  final VoidCallback onReload;
  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> with ReloadOnReconnect {
  @override
  void onReconnected() => widget.onReload();
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  tearDown(() => sl.reset());

  Future<int> reloads(WidgetTester tester,
      {required bool startsConnected, required List<bool> changes}) async {
    final network = _Network(connected: startsConnected);
    sl.registerSingleton<NetworkInfo>(network);
    var count = 0;
    await tester.pumpWidget(_Screen(() => count++));
    await tester.pump();
    for (final change in changes) {
      network.changes.add(change);
      await tester.pump();
    }
    return count;
  }

  testWidgets('should reload when it was opened offline and the network is back',
      (tester) async {
    expect(await reloads(tester, startsConnected: false, changes: [true]), 1);
  });

  testWidgets('should reload once per lost connection', (tester) async {
    expect(
        await reloads(tester,
            startsConnected: true, changes: [false, true, true]),
        1);
  });

  // Android reports the current state as soon as anyone listens.
  testWidgets('should not reload when it was connected all along',
      (tester) async {
    expect(await reloads(tester, startsConnected: true, changes: [true]), 0);
  });
}
