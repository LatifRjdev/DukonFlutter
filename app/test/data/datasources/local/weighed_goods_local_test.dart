import 'dart:io';

import 'package:dukonpro/data/datasources/local/cart_local_datasource.dart';
import 'package:dukonpro/data/datasources/local/product_local_datasource.dart';
import 'package:dukonpro/data/datasources/local/sale_local_datasource.dart';
import 'package:dukonpro/data/sync/sync_queue.dart';
import 'package:dukonpro/domain/entities/product.dart';
import 'package:dukonpro/domain/entities/sale.dart';
import 'package:dukonpro/domain/entities/sale_item.dart';
import 'package:dukonpro/injection.dart';
import 'package:dukonpro/presentation/blocs/pos/cart_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

SaleItem _line(String id, double quantity, String unit) => SaleItem(
      id: id,
      saleId: 'sale',
      productId: 'p-$id',
      productName: id,
      quantity: quantity,
      unit: unit,
      unitPrice: 10,
      total: quantity * 10,
    );

Sale _sale(List<SaleItem> items) => Sale(
      id: 'sale',
      storeId: 'store',
      receiptNo: 'R-1',
      subtotal: 35,
      total: 35,
      paymentType: 'CASH',
      paidAmount: 35,
      items: items,
      createdAt: DateTime(2026, 12, 30),
    );

void main() {
  late Directory folder;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    folder = await Directory.systemTemp.createTemp('dukonpro_db');
    await databaseFactory.setDatabasesPath(folder.path);
  });

  tearDown(() => folder.delete(recursive: true));

  Future<void> keepsFractions(Database db) async {
    final products = ProductLocalDatasourceImpl(database: db);
    final sales = SaleLocalDatasourceImpl(database: db);
    final rice = Product(
      id: 'rice',
      storeId: 'store',
      name: 'Рис',
      sellPrice: 12,
      quantity: 10.5,
      minQuantity: 0.75,
      unit: 'KG',
      createdAt: DateTime(2026, 12, 30),
    );
    await products.saveProduct(rice);
    expect(await products.getProduct('rice'), rice);

    final sale = _sale([_line('rice', 1.5, 'KG'), _line('lamp', 2, 'PCS')]);
    await sales.saveSale(sale);
    expect(await sales.getSale('sale'), sale);
  }

  test('should keep fractions and units in a new database', () async {
    final db = await openAppDatabase();
    addTearDown(db.close);

    await keepsFractions(db);
  });

  test('should keep what the phone already has when the app is updated',
      () async {
    // The tables as version 2 made them.
    final old = await databaseFactory.openDatabase(
      '${folder.path}/dukonpro.db',
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE products (
              id TEXT PRIMARY KEY, store_id TEXT NOT NULL, category_id TEXT,
              category_name TEXT, supplier_id TEXT, name TEXT NOT NULL,
              sku TEXT, barcode TEXT, description TEXT, cost_price REAL,
              sell_price REAL NOT NULL, wholesale_price REAL,
              quantity INTEGER NOT NULL DEFAULT 0,
              min_quantity INTEGER NOT NULL DEFAULT 0,
              unit TEXT NOT NULL DEFAULT 'PCS', image_url TEXT,
              is_active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL,
              updated_at TEXT
            )''');
          await db.execute('''
            CREATE TABLE sales (
              id TEXT PRIMARY KEY, store_id TEXT NOT NULL, customer_id TEXT,
              customer_name TEXT, staff_id TEXT, shift_id TEXT,
              receipt_no TEXT NOT NULL, subtotal REAL NOT NULL,
              discount REAL NOT NULL DEFAULT 0, discount_type TEXT,
              total REAL NOT NULL, payment_type TEXT NOT NULL,
              paid_amount REAL NOT NULL, change_amount REAL NOT NULL DEFAULT 0,
              debt_amount REAL NOT NULL DEFAULT 0, due_date TEXT,
              status TEXT NOT NULL DEFAULT 'COMPLETED', notes TEXT,
              created_at TEXT NOT NULL, synced INTEGER NOT NULL DEFAULT 0
            )''');
          await db.execute('''
            CREATE TABLE sale_items (
              id TEXT PRIMARY KEY, sale_id TEXT NOT NULL,
              product_id TEXT NOT NULL, product_name TEXT NOT NULL,
              quantity INTEGER NOT NULL, unit_price REAL NOT NULL,
              cost_price REAL, discount REAL NOT NULL DEFAULT 0,
              total REAL NOT NULL
            )''');
          await SyncQueue.createTable(db);
        },
      ),
    );
    const at = '2026-12-01T10:00:00.000';
    await old.insert('products', {
      'id': 'lamp', 'store_id': 'store', 'name': 'Лампа', 'sell_price': 5.0,
      'quantity': 7, 'min_quantity': 2, 'unit': 'PCS', 'created_at': at,
    });
    await old.insert('sales', {
      'id': 'old', 'store_id': 'store', 'receipt_no': 'R-0', 'subtotal': 15.0,
      'total': 15.0, 'payment_type': 'CASH', 'paid_amount': 15.0,
      'created_at': at,
    });
    await old.insert('sale_items', {
      'id': 'line', 'sale_id': 'old', 'product_id': 'lamp',
      'product_name': 'Лампа', 'quantity': 3, 'unit_price': 5.0, 'total': 15.0,
    });
    await old.close();

    final db = await openAppDatabase();
    addTearDown(db.close);

    final lamp = await ProductLocalDatasourceImpl(database: db).getProduct('lamp');
    expect((lamp!.quantity, lamp.minQuantity), (7, 2));
    final sale = await SaleLocalDatasourceImpl(database: db).getSale('old');
    expect(sale!.items.single.quantity, 3);
    expect(sale.items.single.unit, 'PCS');
    await keepsFractions(db);
  });

  test('should bring back a cart with weighed goods', () async {
    SharedPreferences.setMockInitialValues({});
    final carts = CartLocalDatasource(await SharedPreferences.getInstance());

    await carts.save(const CartState(items: [
      CartItem(
        productId: 'rice',
        productName: 'Рис',
        unitPrice: 12,
        quantity: 1.5,
        unit: 'KG',
        stockQuantity: 10.5,
      ),
      CartItem(
        productId: 'lamp',
        productName: 'Лампа',
        unitPrice: 5,
        quantity: 2,
        stockQuantity: 7,
      ),
    ]));

    final items = carts.load()!.state.items;
    expect(items.map((i) => (i.quantity, i.stockQuantity, i.unit)),
        [(1.5, 10.5, 'KG'), (2, 7, 'PCS')]);
  });
}
