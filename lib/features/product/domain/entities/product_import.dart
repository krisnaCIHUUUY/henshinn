import 'package:equatable/equatable.dart';

/// Satu baris spreadsheet yang sudah lolos validasi, siap ditulis ke database.
///
/// [rowNumber] adalah nomor baris seperti yang dilihat pemilik di Excel (mulai
/// dari 1, header ikut dihitung), bukan indeks 0-based. Galat yang dilaporkan
/// ke pemilik memakai nomor yang sama, jadi ia bisa langsung mencari barisnya.
class ImportProductRow extends Equatable {
  final int rowNumber;
  final String name;
  final int price;
  final int costPrice;
  final int stock;
  final int lowStockThreshold;
  final String categoryName;
  final String? barcode;

  const ImportProductRow({
    required this.rowNumber,
    required this.name,
    required this.price,
    this.costPrice = 0,
    this.stock = 0,
    this.lowStockThreshold = 5,
    this.categoryName = 'Umum',
    this.barcode,
  });

  @override
  List<Object?> get props => [
    rowNumber,
    name,
    price,
    costPrice,
    stock,
    lowStockThreshold,
    categoryName,
    barcode,
  ];
}

/// Baris yang tidak bisa dipakai, dengan alasan yang bisa dibaca pemilik.
class ImportRowError extends Equatable {
  final int rowNumber;
  final String message;

  const ImportRowError({required this.rowNumber, required this.message});

  @override
  List<Object?> get props => [rowNumber, message];
}

/// Hasil parse satu file: baris valid + galat per baris. Baris yang salah tidak
/// membatalkan baris lain (spec user story 8).
class ParsedProductFile extends Equatable {
  final List<ImportProductRow> rows;
  final List<ImportRowError> errors;

  const ParsedProductFile({required this.rows, required this.errors});

  @override
  List<Object?> get props => [rows, errors];
}

/// Baris valid yang akhirnya tidak jadi diimpor, misalnya karena barcode-nya
/// sudah dipakai produk lain (tiket 05).
class ImportSkippedRow extends Equatable {
  final int rowNumber;
  final String reason;

  const ImportSkippedRow({required this.rowNumber, required this.reason});

  @override
  List<Object?> get props => [rowNumber, reason];
}

/// Ringkasan hasil eksekusi impor ke database.
class ImportSummary extends Equatable {
  final int addedCount;
  final List<ImportSkippedRow> skipped;

  const ImportSummary({required this.addedCount, this.skipped = const []});

  @override
  List<Object?> get props => [addedCount, skipped];
}
