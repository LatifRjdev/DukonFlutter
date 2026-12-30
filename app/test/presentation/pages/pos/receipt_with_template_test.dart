import 'package:bloc_test/bloc_test.dart';
import 'package:dukonpro/core/services/receipt_share_service.dart';
import 'package:dukonpro/core/services/thermal_printer_service.dart';
import 'package:dukonpro/domain/entities/receipt_template.dart';
import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/domain/entities/user.dart';
import 'package:dukonpro/domain/repositories/receipt_template_repository.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/l10n/app_localizations.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_bloc.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_event.dart';
import 'package:dukonpro/presentation/blocs/auth/auth_state.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_bloc.dart';
import 'package:dukonpro/presentation/blocs/store/store_bloc.dart';
import 'package:dukonpro/presentation/pages/pos/receipt_preview_page.dart';
import 'package:dukonpro/presentation/pages/pos/sale_success_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fixtures/fake_receipt_templates.dart';
import '../../../fixtures/mock_blocs.dart';
import '../../../helpers/golden_pump_helper.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Printer extends Mock implements ThermalPrinterService {}

class _Share extends Mock implements ReceiptShareService {}

const _template = ReceiptTemplate(
  header: 'У Алишера',
  footer: 'До встречи',
  showDate: false,
  showDiscount: false,
);

Sale _sale({String? staffName}) => Sale(
      id: 'sale-1',
      storeId: 'store-1',
      receiptNo: 'RCP-0001',
      subtotal: 1000,
      discount: 100,
      total: 900,
      staffName: staffName,
      paymentType: 'CASH',
      paidAmount: 900,
      createdAt: DateTime(2024, 1, 1),
    );

void main() {
  late _Printer printer;
  late _Share share;

  setUpAll(() async {
    registerFallbackValue(const ReceiptTemplate());
    registerFallbackValue(_sale());
    registerFallbackValue(
        await AppLocalizations.delegate.load(const Locale('ru')));
  });

  setUp(() {
    printer = _Printer();
    share = _Share();
    when(() => printer.isConnected).thenReturn(true);
    when(() => printer.printReceipt(
          sale: any(named: 'sale'),
          storeName: any(named: 'storeName'),
          l10n: any(named: 'l10n'),
          cashierName: any(named: 'cashierName'),
          template: any(named: 'template'),
        )).thenAnswer((_) async => true);
    when(() => share.shareReceipt(
          sale: any(named: 'sale'),
          storeName: any(named: 'storeName'),
          l10n: any(named: 'l10n'),
          cashierName: any(named: 'cashierName'),
          template: any(named: 'template'),
        )).thenAnswer((_) async {});
    sl
      ..registerSingleton<ThermalPrinterService>(printer)
      ..registerSingleton<ReceiptShareService>(share)
      ..registerSingleton<ReceiptTemplateRepository>(
          FakeReceiptTemplates(_template));
  });
  tearDown(() => sl.reset());

  Future<void> open(WidgetTester tester, Widget page) async {
    final store = MockStoreBloc();
    when(() => store.state).thenReturn(fakeStoreLoaded());
    final auth = _Auth();
    when(() => auth.state).thenReturn(AuthAuthenticated(User(
      id: 'user-1',
      phone: '+992900000000',
      name: 'Зарина',
      createdAt: DateTime(2024),
    )));
    final cart = CartBloc();
    addTearDown(cart.close);
    await pumpPageWithTheme(
      tester,
      page,
      brightness: Brightness.light,
      size: const Size(412, 1000),
      wrap: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<StoreBloc>.value(value: store),
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<CartBloc>.value(value: cart),
        ],
        child: child,
      ),
    );
  }

  Future<void> verifyPrinted({required String cashier}) async =>
      verify(() => printer.printReceipt(
            sale: any(named: 'sale'),
            storeName: 'Test Store',
            l10n: any(named: 'l10n'),
            cashierName: cashier,
            template: _template,
          )).called(1);

  testWidgets('should show the receipt the way the owner set it up',
      (tester) async {
    await open(tester, ReceiptPreviewPage(sale: _sale(staffName: 'Далер')));

    expect(find.text('У Алишера'), findsOneWidget);
    expect(find.text('Test Store'), findsNothing);
    expect(find.text('До встречи'), findsOneWidget);
    expect(find.text('Кассир: Далер'), findsOneWidget);
    expect(find.textContaining('2024'), findsNothing);
    expect(find.text('Скидка'), findsNothing);
  });

  testWidgets('should print and share it the same way', (tester) async {
    await open(tester, ReceiptPreviewPage(sale: _sale(staffName: 'Далер')));

    await tester.tap(find.text('Печать'));
    await tester.pumpAndSettle();
    await verifyPrinted(cashier: 'Далер');

    // The one on top: the message about printing covers the other.
    await tester.tap(find.byTooltip('Поделиться'));
    await tester.pumpAndSettle();
    verify(() => share.shareReceipt(
          sale: any(named: 'sale'),
          storeName: 'Test Store',
          l10n: any(named: 'l10n'),
          cashierName: 'Далер',
          template: _template,
        )).called(1);
  });

  // The answer to a new sale names nobody, but the one selling is signed in.
  testWidgets('should name the cashier on a receipt printed after a sale',
      (tester) async {
    await open(tester, SaleSuccessPage(sale: _sale()));

    await tester.tap(find.byIcon(Icons.print_outlined));
    await tester.pumpAndSettle();
    await verifyPrinted(cashier: 'Зарина');
  });
}
