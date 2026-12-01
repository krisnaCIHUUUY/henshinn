import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:henshin/core/errors/failures.dart';
import 'package:henshin/features/product/data/parsers/product_xlsx_parser.dart';
import 'package:henshin/features/product/domain/entities/product_import.dart';

/// Membangun file `.xlsx` sungguhan di memori supaya tes membaca bytes seperti
/// aplikasi, bukan memalsukan hasil decode.
Uint8List workbook(List<List<CellValue?>> rows) {
  final excel = Excel.createExcel();
  final sheet = excel[excel.sheetOrder.first];
  for (final row in rows) {
    sheet.appendRow(row);
  }
  return Uint8List.fromList(excel.encode()!);
}

List<CellValue?> header({
  List<String> names = const [
    'Nama',
    'Harga Jual',
    'Harga Modal',
    'Stok',
    'Kategori',
    'Barcode',
    'Ambang Stok',
  ],
}) => names.map<CellValue?>((name) => TextCellValue(name)).toList();

ProductXlsxParser parser() => const ProductXlsxParser();

Failure? failureOf(Either<Failure, ParsedProductFile> either) =>
    either.fold((failure) => failure, (_) => null);

ParsedProductFile? parsedOf(Either<Failure, ParsedProductFile> either) =>
    either.fold((_) => null, (parsed) => parsed);

void main() {
  group('header', () {
    test('kolom wajib hilang menolak seluruh file', () {
      final bytes = workbook([
        [TextCellValue('Nama'), TextCellValue('Stok')],
        [TextCellValue('Kopi'), IntCellValue(10)],
      ]);

      final failure = failureOf(parser().parse(bytes));

      expect(failure, isA<ValidationFailure>());
      expect(failure!.message, contains('Harga Jual'));
    });

    test('tidak peka huruf besar/kecil, kolom asing diabaikan', () {
      final bytes = workbook([
        [
          TextCellValue('nAmA'),
          TextCellValue('HARGA JUAL'),
          TextCellValue('Catatan'),
        ],
        [
          TextCellValue('Kopi'),
          IntCellValue(15000),
          TextCellValue('diabaikan'),
        ],
      ]);

      final parsed = parsedOf(parser().parse(bytes));

      expect(parsed, isNotNull);
      expect(parsed!.rows, hasLength(1));
      expect(parsed.rows.single.name, 'Kopi');
      expect(parsed.rows.single.price, 15000);
    });

    test('spasi berlebih di nama kolom tetap dikenali', () {
      final bytes = workbook([
        [TextCellValue('  Nama  '), TextCellValue('Harga   Jual')],
        [TextCellValue('Kopi'), IntCellValue(15000)],
      ]);

      final parsed = parsedOf(parser().parse(bytes));

      expect(parsed, isNotNull);
      expect(parsed!.rows.single.price, 15000);
    });
  });

  group('uang dan angka', () {
    List<CellValue?> rowWithPrice(CellValue price) => [
      TextCellValue('Kopi'),
      price,
    ];

    test('"Rp 10.000" dibaca 10000', () {
      final bytes = workbook([
        header(),
        rowWithPrice(TextCellValue('Rp 10.000')),
      ]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows.single.price, 10000);
    });

    test('"10.000" dibaca 10000', () {
      final bytes = workbook([header(), rowWithPrice(TextCellValue('10.000'))]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows.single.price, 10000);
    });

    test('angka Excel dibaca apa adanya', () {
      final bytes = workbook([
        header(),
        rowWithPrice(IntCellValue(22500)),
        [TextCellValue('Teh'), DoubleCellValue(8000)],
      ]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows.map((row) => row.price), [22500, 8000]);
    });

    test('desimal ditolak per baris, tidak dibulatkan', () {
      final bytes = workbook([
        header(),
        rowWithPrice(DoubleCellValue(10000.5)),
        rowWithPrice(TextCellValue('10.000,50')),
      ]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows, isEmpty);
      expect(parsed.errors, hasLength(2));
      expect(parsed.errors.first.rowNumber, 2);
      expect(parsed.errors.first.message, contains('Harga Jual'));
      expect(parsed.errors.last.rowNumber, 3);
    });

    test('teks yang bukan angka ditolak per baris', () {
      final bytes = workbook([
        header(),
        rowWithPrice(TextCellValue('sepuluh ribu')),
      ]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows, isEmpty);
      expect(parsed.errors.single.rowNumber, 2);
      expect(parsed.errors.single.message, contains('Harga Jual'));
    });

    test('harga negatif ditolak', () {
      final bytes = workbook([header(), rowWithPrice(IntCellValue(-1000))]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows, isEmpty);
      expect(parsed.errors.single.message, contains('negatif'));
    });
  });

  group('nilai bawaan', () {
    test('kolom opsional kosong memakai nilai spec', () {
      final bytes = workbook([
        header(),
        [TextCellValue('Kopi'), IntCellValue(15000)],
      ]);

      final row = parsedOf(parser().parse(bytes))!.rows.single;

      expect(row.costPrice, 0);
      expect(row.stock, 0);
      expect(row.lowStockThreshold, 5);
      expect(row.categoryName, 'Umum');
      expect(row.barcode, isNull);
    });

    test('nama wajib diisi', () {
      final bytes = workbook([
        header(),
        [TextCellValue('   '), IntCellValue(15000)],
      ]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows, isEmpty);
      expect(parsed.errors.single.message, contains('Nama'));
    });

    test('barcode dipangkas dan kosong jadi null', () {
      final bytes = workbook([
        header(),
        [
          TextCellValue('Kopi'),
          IntCellValue(15000),
          null,
          null,
          null,
          TextCellValue('  899123  '),
        ],
        [
          TextCellValue('Teh'),
          IntCellValue(5000),
          null,
          null,
          null,
          TextCellValue('   '),
        ],
      ]);

      final rows = parsedOf(parser().parse(bytes))!.rows;

      expect(rows[0].barcode, '899123');
      expect(rows[1].barcode, isNull);
    });
  });

  group('baris kosong dan nomor baris', () {
    test('baris kosong sepenuhnya diabaikan', () {
      final bytes = workbook([
        header(),
        [null, null],
        [TextCellValue('Kopi'), IntCellValue(15000)],
        [null, null],
      ]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.rows, hasLength(1));
      expect(parsed.errors, isEmpty);
      // Baris kosong tidak menggeser nomor baris yang dilaporkan.
      expect(parsed.rows.single.rowNumber, 3);
    });

    test('galat membawa nomor baris asli di spreadsheet', () {
      final bytes = workbook([
        header(),
        [TextCellValue('Kopi'), IntCellValue(15000)],
        [TextCellValue('Teh'), TextCellValue('bukan angka')],
        [TextCellValue('Susu'), IntCellValue(20000)],
      ]);

      final parsed = parsedOf(parser().parse(bytes))!;

      expect(parsed.errors.single.rowNumber, 3);
      expect(parsed.rows.map((row) => row.rowNumber), [2, 4]);
    });
  });

  group('batas file', () {
    test('file lebih dari 5 MB ditolak tanpa dibaca', () {
      final bytes = Uint8List(maxProductImportBytes + 1);

      final failure = failureOf(parser().parse(bytes));

      expect(failure, isA<ValidationFailure>());
      expect(failure!.message, contains('5 MB'));
    });

    test('lebih dari 2.000 baris data ditolak', () {
      final rows = <List<CellValue?>>[header()];
      for (var i = 0; i < maxProductImportRows + 1; i++) {
        rows.add([TextCellValue('Produk $i'), IntCellValue(1000)]);
      }

      final failure = failureOf(parser().parse(workbook(rows)));

      expect(failure, isA<ValidationFailure>());
      expect(failure!.message, contains('$maxProductImportRows'));
    });

    test('file rusak / bukan xlsx ditolak dengan pesan jelas', () {
      final failure = failureOf(
        parser().parse(Uint8List.fromList([1, 2, 3, 4])),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure!.message, contains('Excel'));
    });
  });
}
