import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:henshin/core/database/app_database.dart';
import 'package:henshin/core/database/dao/category_dao.dart';
import 'package:henshin/core/database/dao/product_dao.dart';
import 'package:henshin/core/errors/failures.dart';
import 'package:henshin/features/product/data/repositories/product_repository_impl.dart';
import 'package:henshin/features/product/domain/entities/product.dart';
import 'package:henshin/features/product/domain/entities/product_import.dart';
import 'package:henshin/features/product/domain/usecases/import_products.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late ProductRepositoryImpl repository;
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
    repository = ProductRepositoryImpl(ProductDao(db), CategoryDao(db));
    importProducts = ImportProducts(repository);
    // Paksa beforeOpen/seed jalan supaya kategori 'Umum' ada.
    await db.select(db.categories).get();
  });

  tearDown(() => db.close());

  /// Produk yang sudah ada sebelum impor, ditulis lewat jalur yang sama dengan
  /// form produk supaya kategori dan ledger-nya ikut benar.
  Future<int> seedProduct({
    String name = 'Produk Lama',
    int price = 8000,
    int costPrice = 4000,
    int stock = 7,
    String? barcode,
  }) async {
    final umum = (await db.select(db.categories).get()).firstWhere(
      (category) => category.name == 'Umum',
    );
    final result = await repository.addProduct(
      NewProduct(
        name: name,
        price: price,
        costPrice: costPrice,
        stock: stock,
        lowStockThreshold: 2,
        categoryId: umum.id,
        barcode: barcode,
      ),
    );
    return result.fold((failure) => fail(failure.message), (id) => id);
  }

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
    'barcode kembar di dalam file: baris pertama masuk, baris kedua dilewati',
    () async {
      final result = await importProducts([
        row(name: 'Kopi', barcode: 'KEMBAR'),
        row(rowNumber: 3, name: 'Kopi Lain', barcode: 'KEMBAR'),
        row(rowNumber: 4, name: 'Tanpa Barcode'),
      ]);

      final summary = summaryOf(result)!;

      expect(summary.addedCount, 2);
      expect(summary.skipped, hasLength(1));
      expect(summary.skipped.single.rowNumber, 3);
      expect(summary.skipped.single.reason, contains('kembar di dalam file'));
      expect(summary.skipped.single.reason, contains('baris 2'));

      final products = await db.select(db.products).get();
      expect(
        products.map((product) => product.name),
        containsAll(['Kopi', 'Tanpa Barcode']),
      );
      expect(
        products.map((product) => product.name),
        isNot(contains('Kopi Lain')),
      );
      expect(
        products.where((product) => product.barcode == 'KEMBAR'),
        hasLength(1),
      );
    },
  );

  test(
    'barcode yang sudah ada di database: baris dilewati, produk lama utuh',
    () async {
      final id = await seedProduct(
        name: 'Produk Lama',
        price: 8000,
        costPrice: 4000,
        stock: 7,
        barcode: 'LAMA-1',
      );
      final before = (await db.select(db.products).get()).firstWhere(
        (product) => product.id == id,
      );

      final result = await importProducts([
        row(
          name: 'Produk Baru',
          price: 15000,
          costPrice: 9000,
          stock: 20,
          barcode: 'LAMA-1',
        ),
        row(rowNumber: 3, name: 'Tanpa Barcode'),
      ]);

      final summary = summaryOf(result)!;

      expect(summary.addedCount, 1);
      expect(summary.skipped, hasLength(1));
      expect(summary.skipped.single.rowNumber, 2);
      expect(summary.skipped.single.reason, contains('sudah ada di database'));

      final after = (await db.select(db.products).get()).firstWhere(
        (product) => product.id == id,
      );
      expect(after.name, before.name);
      expect(after.price, before.price);
      expect(after.costPrice, before.costPrice);
      expect(after.stock, before.stock);
      expect(after.barcode, before.barcode);

      final products = await db.select(db.products).get();
      expect(products, hasLength(2));
      expect(
        products.map((product) => product.name),
        contains('Tanpa Barcode'),
      );
      expect(
        products.map((product) => product.name),
        isNot(contains('Produk Baru')),
      );
    },
  );

  test(
    'file yang sama boleh diimpor dua kali tanpa menggandakan barcode',
    () async {
      final file = [
        row(name: 'Kopi', barcode: 'ULANG-1'),
        row(rowNumber: 3, name: 'Teh'),
      ];

      final first = summaryOf(await importProducts(file))!;
      expect(first.addedCount, 2);
      expect(first.skipped, isEmpty);

      final second = summaryOf(await importProducts(file))!;
      expect(second.addedCount, 1);
      expect(second.skipped, hasLength(1));
      expect(second.skipped.single.rowNumber, 2);
      expect(second.skipped.single.reason, contains('sudah ada di database'));

      final products = await db.select(db.products).get();
      expect(
        products.where((product) => product.barcode == 'ULANG-1'),
        hasLength(1),
      );
      // Baris tanpa barcode tidak ikut terlempar oleh aturan ini.
      expect(products.where((product) => product.name == 'Teh'), hasLength(2));
    },
  );

  test(
    'kegagalan di tengah transaksi membatalkan produk, ledger, dan kategori',
    () async {
      // Barcode kembar sekarang dilewati, jadi kegagalan DB dipaksa lewat
      // trigger: satu-satunya cara membuktikan rollback tanpa menguji jalur
      // yang justru sengaja tidak ada.
      await db.customStatement(
        "CREATE TRIGGER tolak_boom BEFORE INSERT ON products "
        "WHEN NEW.name = 'Boom' BEGIN SELECT RAISE(ABORT, 'boom uji'); END;",
      );
      final before = await db.select(db.categories).get();

      final result = await importProducts([
        row(name: 'Pertama', barcode: 'AMAN-1', categoryName: 'Baru'),
        row(rowNumber: 3, name: 'Boom'),
      ]);

      expect(failureOf(result), isA<DatabaseFailure>());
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
