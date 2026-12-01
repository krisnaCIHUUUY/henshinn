import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:henshin/core/database/app_database.dart';
import 'package:henshin/core/database/dao/category_dao.dart';
import 'package:henshin/core/database/dao/product_dao.dart';
import 'package:henshin/core/errors/failures.dart';
import 'package:henshin/features/product/data/repositories/product_repository_impl.dart';
import 'package:henshin/features/product/domain/entities/product_import.dart';
import 'package:henshin/features/product/domain/usecases/import_products.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late ImportProducts importProducts;

  ImportProductRow row({
    int rowNumber = 2,
    String name = 'Kopi',
    int price = 15000,
    int costPrice = 9000,
    int stock = 10,
    int lowStockThreshold = 5,
    String categoryName = 'Umum',
    String? barcode,
  }) => ImportProductRow(
    rowNumber: rowNumber,
    name: name,
    price: price,
    costPrice: costPrice,
    stock: stock,
    lowStockThreshold: lowStockThreshold,
    categoryName: categoryName,
    barcode: barcode,
  );

  Failure? failureOf(Either<Failure, ImportSummary> either) =>
      either.fold((failure) => failure, (_) => null);

  ImportSummary? summaryOf(Either<Failure, ImportSummary> either) =>
      either.fold((_) => null, (summary) => summary);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    importProducts = ImportProducts(
      ProductRepositoryImpl(ProductDao(db), CategoryDao(db)),
    );
    // Paksa beforeOpen/seed jalan supaya kategori 'Umum' ada.
    await db.select(db.categories).get();
  });

  tearDown(() => db.close());

  test('N baris valid masuk sekaligus; stok awal bukan nol menulis satu baris ledger', () async {
    final result = await importProducts([
      row(name: 'Kopi', stock: 10),
      row(rowNumber: 3, name: 'Teh', stock: 4, barcode: 'T-1'),
      row(rowNumber: 4, name: 'Susu', stock: 0),
    ]);

    final summary = summaryOf(result);

    expect(summary, isNotNull);
    expect(summary!.addedCount, 3);

    final products = await db.select(db.products).get();
    expect(products.map((product) => product.name), ['Kopi', 'Teh', 'Susu']);
    expect(products.map((product) => product.price), [15000, 15000, 15000]);
    expect(products.every((product) => product.isActive), isTrue);
    expect(products.every((product) => product.imagePath == null), isTrue);

    // ADR-011: stok awal ditulis sebagai barang masuk. Stok 0 bukan perubahan,
    // jadi tidak meninggalkan baris ledger — sama seperti addProduct.
    final movements = await db.select(db.stockMovements).get();
    expect(movements, hasLength(2));
    expect(movements.every((movement) => movement.type == 'in'), isTrue);
    expect(movements.every((movement) => movement.note == 'Stok awal'), isTrue);
    expect(
      movements.map((movement) => movement.quantity),
      containsAll([10, 4]),
    );
  });

  test(
    'kategori baru dibuat, kapitalisasi tidak memecah, kosong jadi Umum',
    () async {
      final result = await importProducts([
        row(name: 'Beras', categoryName: 'sembako'),
        row(rowNumber: 3, name: 'Gula', categoryName: 'Sembako'),
        row(rowNumber: 4, name: 'Kopi', categoryName: '   '),
      ]);

      expect(summaryOf(result)!.addedCount, 3);

      final categories = await db.select(db.categories).get();
      final sembako = categories
          .where((category) => category.name.toLowerCase() == 'sembako')
          .toList();
      expect(sembako, hasLength(1));

      final products = await db.select(db.products).get();
      final byName = {for (final product in products) product.name: product};
      expect(byName['Beras']!.categoryId, sembako.single.id);
      expect(byName['Gula']!.categoryId, sembako.single.id);
      expect(
        byName['Kopi']!.categoryId,
        categories.firstWhere((category) => category.name == 'Umum').id,
      );
    },
  );

  test(
    'kegagalan di tengah transaksi membatalkan produk, ledger, dan kategori',
    () async {
      final before = await db.select(db.categories).get();

      final result = await importProducts([
        row(name: 'Pertama', barcode: 'KEMBAR', categoryName: 'Baru'),
        row(rowNumber: 3, name: 'Kedua', barcode: 'KEMBAR'),
      ]);

      expect(failureOf(result), isA<ValidationFailure>());
      expect(await db.select(db.products).get(), isEmpty);
      expect(await db.select(db.stockMovements).get(), isEmpty);
      expect(await db.select(db.categories).get(), hasLength(before.length));
    },
  );

  test(
    'baris tidak valid ditolak dengan nomor baris, tanpa menyentuh DB',
    () async {
      final result = await importProducts([row(rowNumber: 7, price: -1)]);

      final failure = failureOf(result);

      expect(failure, isA<ValidationFailure>());
      expect(failure!.message, contains('Baris 7'));
      expect(await db.select(db.products).get(), isEmpty);
    },
  );

  test('daftar kosong ditolak', () async {
    final result = await importProducts([]);

    expect(failureOf(result), isA<ValidationFailure>());
  });
}
