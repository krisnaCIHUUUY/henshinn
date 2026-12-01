import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:excel_plus/excel_plus.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/product_import.dart';

/// Batas file yang disepakati di spec impor produk.
const int maxProductImportBytes = 5 * 1024 * 1024;
const int maxProductImportRows = 2000;

/// Header yang wajib ada. Kuncinya sudah dinormalkan (huruf kecil, satu spasi).
const Map<String, String> _requiredColumns = {
  'nama': 'Nama',
  'harga jual': 'Harga Jual',
};

/// Header opsional. Kolom lain di luar daftar ini diabaikan.
const Set<String> _knownColumns = {
  'nama',
  'harga jual',
  'harga modal',
  'stok',
  'kategori',
  'barcode',
  'ambang stok',
};

/// Parser `.xlsx` -> baris produk tervalidasi + galat per baris.
///
/// Fungsi murni: tidak menyentuh file, database, platform, atau UI, sehingga
/// aman dijalankan di isolate (spec §Keputusan implementasi). Menerima
/// [Uint8List] karena `FilePick.readBytes` sudah mengembalikan bytes dan file
/// impor dibatasi 5 MB, jadi tidak perlu streaming.
class ProductXlsxParser {
  const ProductXlsxParser();

  Either<Failure, ParsedProductFile> parse(Uint8List bytes) {
    if (bytes.length > maxProductImportBytes) {
      return const Left(
        ValidationFailure(
          'Ukuran file lebih dari 5 MB. Perkecil file lalu coba lagi.',
        ),
      );
    }

    final List<List<Data?>> table;
    try {
      final workbook = Excel.decodeBytes(bytes);
      final sheetName = workbook.sheetOrder.isEmpty
          ? null
          : workbook.sheetOrder.first;
      if (sheetName == null) {
        return const Left(ValidationFailure('File tidak berisi lembar kerja.'));
      }
      table = workbook[sheetName].rows;
    } catch (_) {
      return const Left(
        ValidationFailure(
          'File tidak bisa dibaca sebagai Excel. Pastikan file berformat '
          '.xlsx dan tidak rusak.',
        ),
      );
    }

    final headerIndex = table.indexWhere(_rowHasContent);
    if (headerIndex < 0) {
      return const Left(
        ValidationFailure(
          'File tidak berisi data produk. Baris pertama harus berisi header '
          'kolom.',
        ),
      );
    }

    final columns = _columnIndexes(table[headerIndex]);
    final missing = _requiredColumns.entries
        .where((entry) => !columns.containsKey(entry.key))
        .map((entry) => entry.value)
        .toList();
    if (missing.isNotEmpty) {
      return Left(
        ValidationFailure(
          'Kolom wajib tidak ditemukan: ${missing.join(', ')}. '
          'Baris pertama file harus berisi header kolom.',
        ),
      );
    }

    final dataIndexes = <int>[];
    for (var i = headerIndex + 1; i < table.length; i++) {
      if (!_rowHasContent(table[i])) continue;
      dataIndexes.add(i);
      if (dataIndexes.length > maxProductImportRows) {
        return const Left(
          ValidationFailure(
            'File berisi lebih dari $maxProductImportRows baris data. '
            'Bagi file menjadi beberapa bagian lalu impor satu per satu.',
          ),
        );
      }
    }

    final rows = <ImportProductRow>[];
    final errors = <ImportRowError>[];
    for (final index in dataIndexes) {
      final parsed = _parseRow(index + 1, table[index], columns);
      if (parsed.error != null) {
        errors.add(
          ImportRowError(rowNumber: index + 1, message: parsed.error!),
        );
      } else {
        rows.add(parsed.row!);
      }
    }

    return Right(ParsedProductFile(rows: rows, errors: errors));
  }

  ({ImportProductRow? row, String? error}) _parseRow(
    int rowNumber,
    List<Data?> cells,
    Map<String, int> columns,
  ) {
    Data? cell(String column) {
      final index = columns[column];
      if (index == null || index >= cells.length) return null;
      return cells[index];
    }

    final name = _text(cell('nama')).trim();
    if (name.isEmpty) {
      return (row: null, error: 'Nama wajib diisi');
    }

    final price = _parseInteger(cell('harga jual'), 'Harga Jual');
    if (price.error != null) return (row: null, error: price.error);
    if (price.value == null) {
      return (row: null, error: 'Harga Jual wajib diisi');
    }
    if (price.value! < 0) {
      return (row: null, error: 'Harga Jual tidak boleh negatif');
    }

    final costPrice = _parseOptionalInteger(cell('harga modal'), 'Harga Modal');
    if (costPrice.error != null) return (row: null, error: costPrice.error);
    if (costPrice.value! < 0) {
      return (row: null, error: 'Harga Modal tidak boleh negatif');
    }

    final stock = _parseOptionalInteger(cell('stok'), 'Stok');
    if (stock.error != null) return (row: null, error: stock.error);
    if (stock.value! < 0) {
      return (row: null, error: 'Stok tidak boleh negatif');
    }

    final threshold = _parseOptionalInteger(
      cell('ambang stok'),
      'Ambang Stok',
      fallback: 5,
    );
    if (threshold.error != null) return (row: null, error: threshold.error);
    if (threshold.value! < 0) {
      return (row: null, error: 'Ambang Stok tidak boleh negatif');
    }

    final category = _text(cell('kategori')).trim();
    final barcode = _text(cell('barcode')).trim();

    return (
      row: ImportProductRow(
        rowNumber: rowNumber,
        name: name,
        price: price.value!,
        costPrice: costPrice.value!,
        stock: stock.value!,
        lowStockThreshold: threshold.value!,
        categoryName: category.isEmpty ? 'Umum' : category,
        barcode: barcode.isEmpty ? null : barcode,
      ),
      error: null,
    );
  }

  ({int? value, String? error}) _parseOptionalInteger(
    Data? cell,
    String label, {
    int fallback = 0,
  }) {
    final parsed = _parseInteger(cell, label);
    if (parsed.error != null) return parsed;
    return (value: parsed.value ?? fallback, error: null);
  }

  /// Uang dan jumlah stok selalu `int` rupiah. Nilai desimal ditolak, tidak
  /// dibulatkan diam-diam (spec user story 16).
  ({int? value, String? error}) _parseInteger(Data? cell, String label) {
    final value = cell?.value;
    if (value == null) return (value: null, error: null);

    switch (value) {
      case IntCellValue():
        return (value: value.value, error: null);
      case DoubleCellValue():
        final number = value.value;
        if (number.isNaN ||
            number.isInfinite ||
            number != number.truncateToDouble()) {
          return (
            value: null,
            error: '$label harus angka bulat, bukan desimal',
          );
        }
        // Excel menyimpan semua angka sebagai double; batas ini menjaga
        // konversi ke int tidak kehilangan presisi.
        if (number.abs() >= 1e15) {
          return (value: null, error: '$label terlalu besar');
        }
        return (value: number.toInt(), error: null);
      case TextCellValue():
        return _parseIntegerText(value.value.toString(), label);
      case FormulaCellValue():
        final cached = value.cachedValue?.trim();
        if (cached == null || cached.isEmpty) {
          return (
            value: null,
            error:
                '$label berisi rumus yang belum dihitung. Ganti dengan angka.',
          );
        }
        return _parseIntegerText(cached, label);
      case BoolCellValue():
        return (value: null, error: '$label harus angka, bukan teks');
      case DateCellValue():
      case DateTimeCellValue():
      case TimeCellValue():
        return (value: null, error: '$label harus angka, bukan tanggal');
      case CellErrorValue():
        return (value: null, error: '$label berisi error ${value.value}');
    }
  }

  ({int? value, String? error}) _parseIntegerText(String raw, String label) {
    var text = raw.trim();
    if (text.isEmpty) return (value: null, error: null);

    // "Rp 10.000" dan "10.000" sama-sama 10000. Titik hanya pemisah ribuan;
    // koma atau sisa non-digit lain berarti desimal/teks dan ditolak.
    text = text.replaceFirst(RegExp(r'^rp\.?\s*', caseSensitive: false), '');
    text = text.replaceAll(RegExp(r'\s+'), '').replaceAll('.', '');
    if (text.isEmpty) return (value: null, error: null);
    if (!RegExp(r'^-?\d+$').hasMatch(text)) {
      return (
        value: null,
        error: '$label harus angka bulat rupiah (contoh: 10.000)',
      );
    }

    final parsed = int.tryParse(text);
    if (parsed == null) return (value: null, error: '$label terlalu besar');
    return (value: parsed, error: null);
  }

  Map<String, int> _columnIndexes(List<Data?> header) {
    final columns = <String, int>{};
    for (var i = 0; i < header.length; i++) {
      final name = _text(header[i])
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), ' ');
      if (name.isEmpty || !_knownColumns.contains(name)) continue;
      // Kolom kembar: yang pertama menang, sisanya diabaikan seperti kolom
      // tak dikenal.
      columns.putIfAbsent(name, () => i);
    }
    return columns;
  }

  bool _rowHasContent(List<Data?> row) {
    return row.any((cell) => _text(cell).trim().isNotEmpty);
  }

  String _text(Data? cell) {
    final value = cell?.value;
    if (value == null) return '';
    return switch (value) {
      TextCellValue() => value.value.toString(),
      IntCellValue() => value.value.toString(),
      DoubleCellValue() => _doubleText(value.value),
      BoolCellValue() => value.value ? 'TRUE' : 'FALSE',
      DateCellValue() => value.toString(),
      DateTimeCellValue() => value.toString(),
      TimeCellValue() => value.toString(),
      CellErrorValue() => value.value,
      FormulaCellValue() => value.cachedValue ?? value.formula,
    };
  }

  /// Barcode yang diketik di Excel sering tersimpan sebagai angka. Untuk angka
  /// bulat, tampilkan tanpa ".0" supaya barcode tidak berubah bentuk.
  String _doubleText(double number) {
    if (number == number.truncateToDouble() && number.abs() < 1e15) {
      return number.toInt().toString();
    }
    return number.toString();
  }
}
