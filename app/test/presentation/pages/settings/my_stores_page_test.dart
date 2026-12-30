import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dukonpro/core/network/dio_client.dart';
import 'package:dukonpro/domain/entities/store.dart';
import 'package:dukonpro/domain/entities/user.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_event.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/blocs/store/store_event.dart';
import 'package:dukonpro/presentation/blocs/store/store_state.dart';
import 'package:dukonpro/presentation/pages/settings/my_stores_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _FakeDioClient extends Fake implements DioClient {
  final deleted = <String>[];
  Map<dynamic, dynamic>? lastPut;
  bool putShouldFail = false;
  int putCallCount = 0;
  String? lastPutName;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: [
        {
          'id': 'store-1',
          'ownerId': 'owner',
          'name': 'Test_Store_2',
          'category': 'GROCERY',
          'address': '',
          'phone': '',
        },
      ] as T,
    );
  }

  @override
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Options? options,
  }) async {
    deleted.add(path);
    return Response<T>(requestOptions: RequestOptions(path: path));
  }

  @override
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Options? options,
  }) async {
    putCallCount++;
    lastPut = data as Map;
    lastPutName = data['name'] as String?;
    if (putShouldFail) {
      throw DioException(
        requestOptions: RequestOptions(path: path),
        type: DioExceptionType.connectionError,
      );
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: data as T,
    );
  }
}

void main() {
  late _MockAuthBloc authBloc;
  late MockStoreBloc storeBloc;
  late _FakeDioClient dioClient;

  void signIn(String userId) =>
      when(() => authBloc.state).thenReturn(AuthAuthenticated(User(
        id: userId,
        phone: '+992900000000',
        name: 'Test',
        createdAt: DateTime(2026),
      )));

  setUp(() {
    authBloc = _MockAuthBloc();
    signIn('owner');
    storeBloc = MockStoreBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());

    dioClient = _FakeDioClient();
    if (sl.isRegistered<DioClient>()) sl.unregister<DioClient>();
    sl.registerSingleton<DioClient>(dioClient);
  });

  tearDown(() {
    authBloc.close();
    storeBloc.close();
    if (sl.isRegistered<DioClient>()) sl.unregister<DioClient>();
  });

  Widget wrapWithBloc(Widget child) => MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<StoreBloc>.value(value: storeBloc),
        ],
        child: child,
      );

  Future<void> openEditSheet(WidgetTester tester) async {
    await pumpPageWithTheme(
      tester,
      const MyStoresPage(),
      brightness: Brightness.light,
      wrap: wrapWithBloc,
      size: const Size(412, 900),
    );
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
  }

  group('MyStoresPage edit form', () {
    // Regression test: the edit form used plain TextFields with no
    // validator, so an empty name went straight to the server, which
    // 400'd with a generic "Некорректные данные" toast while the sheet
    // itself had already closed unconditionally — losing the user's
    // edits. Fixed by wrapping the fields in a Form with a validator and
    // only popping the sheet on success.
    testWidgets(
        'blocks submission client-side when name is cleared, without '
        'calling the API', (tester) async {
      await openEditSheet(tester);

      final nameField = find.widgetWithText(TextFormField, 'Название *');
      await tester.enterText(nameField, '');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.text('Введите название'), findsOneWidget);
      expect(dioClient.putCallCount, 0);
      // The sheet is still open — its own "Сохранить" button is still there.
      expect(find.text('Сохранить'), findsOneWidget);
    });

    testWidgets(
        'keeps the sheet open with the entered data when saving fails, '
        'instead of closing unconditionally', (tester) async {
      dioClient.putShouldFail = true;
      await openEditSheet(tester);

      final nameField = find.widgetWithText(TextFormField, 'Название *');
      await tester.enterText(nameField, 'Edited_Name');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(dioClient.putCallCount, 1);
      // Sheet is still open with the edited value intact, not discarded.
      expect(find.text('Edited_Name'), findsOneWidget);
      expect(find.text('Сохранить'), findsOneWidget);
    });

    testWidgets('closes the sheet and saves when the name is valid',
        (tester) async {
      await openEditSheet(tester);

      final nameField = find.widgetWithText(TextFormField, 'Название *');
      await tester.enterText(nameField, 'Edited_Name');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(dioClient.putCallCount, 1);
      expect(dioClient.lastPutName, 'Edited_Name');
      // The bottom sheet's own Сохранить button is gone — it closed.
      expect(find.widgetWithText(TextFormField, 'Название *'), findsNothing);
    });
  });

  group('MyStoresPage', () {
    testWidgets('should keep the mark while the stores are loaded again',
        (tester) async {
      final store = Store(
        id: 'store-1',
        ownerId: 'owner',
        name: 'Test_Store_2',
        category: 'GROCERY',
        currency: 'TJS',
        createdAt: DateTime(2026),
      );
      final loaded = StoreLoaded(stores: [store], selectedStore: store);
      final states = StreamController<StoreState>();
      addTearDown(states.close);
      whenListen(storeBloc, states.stream, initialState: loaded);
      await pumpPageWithTheme(
        tester,
        const MyStoresPage(),
        brightness: Brightness.light,
        wrap: wrapWithBloc,
      );
      expect(find.text('Активный'), findsOneWidget);

      states.add(StoreLoading());
      await tester.pump();
      await tester.pump();
      expect(find.text('Активный'), findsOneWidget);
    });

    testWidgets('should delete a store once the owner confirms',
        (tester) async {
      await openEditSheet(tester);

      await tester.tap(find.text('Удалить магазин'));
      await tester.pumpAndSettle();
      expect(find.text('Удалить магазин?'), findsOneWidget);
      expect(find.textContaining('Test_Store_2'), findsWidgets);
      expect(dioClient.deleted, isEmpty);

      await tester.tap(find.widgetWithText(TextButton, 'Удалить'));
      await tester.pumpAndSettle();
      expect(dioClient.deleted, ['/stores/store-1']);
      verify(() => storeBloc.add(StoreLoadRequested())).called(1);
      // The sheet of a store that is gone.
      expect(find.text('Сохранить'), findsNothing);
    });

    testWidgets('should not offer deleting to anyone but the owner',
        (tester) async {
      signIn('admin');
      await openEditSheet(tester);

      expect(find.text('Удалить магазин'), findsNothing);
      expect(find.text('Сохранить'), findsOneWidget);
    });

    testWidgets('should say that the phone is wrong before sending it',
        (tester) async {
      await openEditSheet(tester);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Телефон'), '123');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Введите 9 цифр номера'), findsOneWidget);
      expect(dioClient.putCallCount, 0);
    });

    testWidgets('should save a store that has no phone', (tester) async {
      await openEditSheet(tester);

      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      // The server refuses an empty string, and takes null for "none".
      expect(dioClient.lastPut, containsPair('phone', null));
    });
  });
}
