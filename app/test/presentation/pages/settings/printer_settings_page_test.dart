import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/presentation/blocs/printer/printer_bloc.dart';
import 'package:dukonpro/presentation/blocs/printer/printer_event.dart';
import 'package:dukonpro/presentation/blocs/printer/printer_state.dart';
import 'package:dukonpro/presentation/pages/settings/printer_settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/golden_pump_helper.dart';

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

void main() {
  testWidgets('should say what to do when no printer was found',
      (tester) async {
    final bloc = _MockPrinterBloc();
    addTearDown(bloc.close);
    when(() => bloc.state).thenReturn(const PrinterState(nothingFound: true));
    await pumpPageWithTheme(
      tester,
      const PrinterSettingsPage(),
      brightness: Brightness.light,
      wrap: (child) =>
          BlocProvider<PrinterBloc>.value(value: bloc, child: child),
    );

    expect(find.textContaining('Принтеры не найдены'), findsOneWidget);
  });
}
