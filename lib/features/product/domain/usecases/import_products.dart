import 'package:dartz/dartz.dart';
import 'package:henshin/core/errors/failures.dart';
import 'package:henshin/features/product/domain/entities/product_import.dart';
import 'package:henshin/features/product/domain/repositories/product_repository.dart';

/// Menulis semua baris valid hasil parse dalam satu transaksi database.
///
/// Tidak lewat `ProductBloc`: layar memanggil use case langsung, mengikuti pola
/// `RestoreAction`/ADR-028. Daftar produk tetap ter-update karena
/// `watchAllProducts` reaktif.
class ImportProducts {
  final ProductRepository repository;

  ImportProducts(this.repository);

  Future<Either<Failure, ImportSummary>> call(List<ImportProductRow> rows) {
    return repository.importProducts(rows);
  }
}
