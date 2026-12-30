import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:dukonpro/core/network/network_info.dart';
import 'package:dukonpro/data/sync/sync_engine.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/widgets/common/offline_banner.dart';

import '../../../helpers/golden_pump_helper.dart';

class _MockSyncEngine extends Mock implements SyncEngine {}

class _MockSyncQueue extends Mock implements SyncQueue {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late _MockSyncQueue queue;

  setUp(() async {
    await sl.reset();
    final engine = _MockSyncEngine();
    final network = _MockNetworkInfo();
    queue = _MockSyncQueue();
    when(() => engine.syncStatus).thenAnswer((_) => const Stream.empty());
    when(() => network.isConnected).thenAnswer((_) async => true);
    when(() => network.onConnectivityChanged)
        .thenAnswer((_) => const Stream.empty());
    when(() => queue.pendingCount()).thenAnswer((_) async => 0);
    sl.registerSingleton<SyncEngine>(engine);
    sl.registerSingleton<SyncQueue>(queue);
    sl.registerSingleton<NetworkInfo>(network);
  });

  tearDown(() => sl.reset());

  testWidgets('should lead to the refused sales when the server refused some',
      (tester) async {
    when(() => queue.failedCount()).thenAnswer((_) async => 2);
    var opened = 0;

    await pumpPageWithTheme(
      tester,
      Scaffold(body: OfflineBanner(
          onShowFailed: () => opened++, child: const SizedBox.shrink())),
      brightness: Brightness.light,
    );

    expect(find.text('Не отправлено: 2'), findsOneWidget);
    await tester.tap(find.text('Посмотреть'));
    expect(opened, 1);
  });

  testWidgets('should stay hidden when everything was sent', (tester) async {
    when(() => queue.failedCount()).thenAnswer((_) async => 0);

    await pumpPageWithTheme(
      tester,
      Scaffold(body: OfflineBanner(
          onShowFailed: () {}, child: const SizedBox.shrink())),
      brightness: Brightness.light,
    );

    expect(find.byType(Text), findsNothing);
  });

  // As in the app: above every page, so nothing gives it a font or a place.
  Future<void> pumpAbovePages(WidgetTester tester) => pumpPageWithTheme(
        tester,
        MediaQuery(
          data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 50),
              viewPadding: EdgeInsets.only(top: 50)),
          child: OfflineBanner(
            onShowFailed: () {},
            child: Builder(
              builder: (context) => SizedBox(
                key: ValueKey(MediaQuery.paddingOf(context).top),
              ),
            ),
          ),
        ),
        brightness: Brightness.light,
      );

  testWidgets('should be readable below the clock when some were refused',
      (tester) async {
    when(() => queue.failedCount()).thenAnswer((_) async => 1);

    await pumpAbovePages(tester);

    final message = find.text('Не отправлено: 1');
    expect(tester.getTopLeft(message).dy, greaterThanOrEqualTo(50));
    final style = tester.renderObject<RenderParagraph>(message).text.style!;
    expect(style.fontFamily, isNot('monospace'));
    expect(style.decoration, isNot(TextDecoration.underline));
    // The clock's place is taken by now; the page must not leave it again.
    expect(find.byKey(const ValueKey(0.0)), findsOneWidget);
  });

  testWidgets('should leave the page as it is when everything was sent',
      (tester) async {
    when(() => queue.failedCount()).thenAnswer((_) async => 0);

    await pumpAbovePages(tester);

    expect(find.byKey(const ValueKey(50.0)), findsOneWidget);
  });

  // Every page hides what is under it from a screen reader, and the banner is
  // not under it.
  testWidgets('should be read out by a screen reader above a page',
      (tester) async {
    when(() => queue.failedCount()).thenAnswer((_) async => 1);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      builder: (_, child) => OfflineBanner(onShowFailed: () {}, child: child!),
      home: const Scaffold(body: Text('Касса')),
    ));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Не отправлено: 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Посмотреть'), findsOneWidget);
    expect(find.bySemanticsLabel('Касса'), findsOneWidget);
    handle.dispose();
  });
}
