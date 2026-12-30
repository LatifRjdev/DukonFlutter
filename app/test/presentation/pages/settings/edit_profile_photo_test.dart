import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/user.dart';
import 'package:dukonpro/presentation/blocs/settings/settings_bloc.dart';
import 'package:dukonpro/presentation/blocs/settings/settings_event.dart';
import 'package:dukonpro/presentation/blocs/settings/settings_state.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/settings/edit_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

void main() {
  late _MockSettingsBloc settingsBloc;
  late MockStoreBloc storeBloc;

  setUp(() {
    settingsBloc = _MockSettingsBloc();
    storeBloc = MockStoreBloc();
    when(() => storeBloc.state).thenReturn(fakeStoreLoaded());
  });

  tearDown(() {
    settingsBloc.close();
    storeBloc.close();
  });

  Future<void> open(WidgetTester tester, {String? avatar}) async {
    final loaded = SettingsLoaded(User(
      id: 'test-owner-id',
      phone: '+992900000000',
      name: 'Test User',
      avatar: avatar,
      createdAt: DateTime(2026),
    ));
    whenListen<SettingsState>(settingsBloc, Stream.value(loaded),
        initialState: loaded);
    await pumpPageWithTheme(
      tester,
      const EditProfilePage(),
      brightness: Brightness.light,
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<SettingsBloc>.value(value: settingsBloc),
          BlocProvider<StoreBloc>.value(value: storeBloc),
        ],
        child: child,
      ),
      size: const Size(412, 900),
    );
  }

  testWidgets('should send the photo that was chosen', (tester) async {
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => '/tmp/me.jpg');
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await open(tester);

    await tester.tap(find.text('Изменить фото'));
    await tester.pumpAndSettle();
    verify(() => settingsBloc.add(const SettingsPhotoPicked('/tmp/me.jpg')))
        .called(1);
  });

  testWidgets('should show the photo the person has', (tester) async {
    await open(tester, avatar: '/photos/a.jpg');

    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect((avatar.backgroundImage! as NetworkImage).url,
        endsWith('/photos/a.jpg'));
    tester.takeException();
  });
}
