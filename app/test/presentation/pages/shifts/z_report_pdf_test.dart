// ignore_for_file: depend_on_referenced_packages, implementation_imports
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/domain/entities/z_report.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_bloc.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_event.dart';
import 'package:dukonpro/presentation/blocs/shift/shift_state.dart';
import 'package:dukonpro/presentation/pages/shifts/z_report_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:printing/src/interface.dart';

import '../../../fixtures/pdf_probe.dart';
import '../../../fixtures/real_work.dart';
import '../../../helpers/golden_pump_helper.dart';

class _Shifts extends MockBloc<ShiftEvent, ShiftState> implements ShiftBloc {}

class _Printing extends Fake
    with MockPlatformInterfaceMixin
    implements PrintingPlatform {
  Uint8List? shared;

  @override
  Future<bool> sharePdf(
    Uint8List bytes,
    String filename,
    Rect bounds,
    String? subject,
    String? body,
    List<String>? emails,
  ) async {
    shared = bytes;
    return true;
  }
}

void main() {
  testWidgets('should share a Z-report that can be read', (tester) async {
    final printing = _Printing();
    PrintingPlatform.instance = printing;
    final shifts = _Shifts();
    when(() => shifts.state).thenReturn(ZReportLoaded(
      report: ZReport(
        staffName: 'Зарина',
        openedAt: DateTime(2026, 12, 29, 9),
        closedAt: DateTime(2026, 12, 29, 18),
        durationHours: 9,
        durationMinutes: 0,
        salesCount: 3,
        cashTotal: 100,
        salesTotal: 100,
      ),
    ));
    await pumpPageWithTheme(
      tester,
      const ZReportPage(storeId: 'store-1', shiftId: 'shift-1'),
      brightness: Brightness.light,
      size: const Size(412, 1800),
      wrap: (child) =>
          BlocProvider<ShiftBloc>.value(value: shifts, child: child),
    );

    await tester.tap(find.text('Поделиться'));
    await waitFor(tester, () => printing.shared != null);

    expect(hasOnlyEmbeddedFonts(printing.shared!), isTrue);
  });
}
