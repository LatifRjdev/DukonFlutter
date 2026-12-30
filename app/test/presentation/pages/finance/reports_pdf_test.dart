// ignore_for_file: depend_on_referenced_packages
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_bloc.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_event.dart';
import 'package:dukonpro/presentation/blocs/subscription/subscription_state.dart';
import 'package:dukonpro/presentation/pages/finance/reports_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../fixtures/pdf_probe.dart';
import '../../../fixtures/real_work.dart';

class _Subscription extends MockBloc<SubscriptionEvent, SubscriptionState>
    implements SubscriptionBloc {}

class _Paths extends PathProviderPlatform {
  _Paths(this.path);
  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

class _Share extends SharePlatform {
  String? shared;

  @override
  Future<ShareResult> shareXFiles(
    List<XFile> files, {
    List<String>? fileNameOverrides,
    String? subject,
    String? text,
    Rect? sharePositionOrigin,
  }) async {
    shared = files.single.path;
    return const ShareResult('ok', ShareResultStatus.success);
  }
}

// Half a year of sales.
class _SalesDio extends Fake implements DioClient {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async =>
      Response<T>(
        requestOptions: RequestOptions(path: path),
        data: {
          'byDate': [
            for (var day = 0; day < 180; day++)
              {'date': 'день $day', 'count': 1, 'revenue': 10, 'avgCheck': 10},
          ],
        } as T,
      );
}

void main() {
  late Directory folder;
  late _Share share;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('reports_pdf');
    PathProviderPlatform.instance = _Paths(folder.path);
    SharePlatform.instance = share = _Share();
    sl.registerSingleton<DioClient>(_SalesDio());
  });
  tearDown(() {
    sl.reset();
    folder.deleteSync(recursive: true);
  });

  testWidgets('should save a report that can be read, down to its last line',
      (tester) async {
    final store = MockStoreBloc();
    when(() => store.state).thenReturn(fakeStoreLoaded());
    final subscription = _Subscription();
    when(() => subscription.state).thenReturn(SubscriptionInitial());
    // Above the app, as in the real one: the export sheet is a route of its own.
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider<StoreBloc>.value(value: store),
        BlocProvider<SubscriptionBloc>.value(value: subscription),
      ],
      child: const MaterialApp(
        locale: Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReportsPage(storeId: 'test-store-id'),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Скачать PDF'));
    await waitFor(tester, () => share.shared != null);
    final pdf = File(share.shared!).readAsBytesSync();

    expect(hasOnlyEmbeddedFonts(pdf), isTrue);
    expect(pageCount(pdf), greaterThan(3));
  });
}
