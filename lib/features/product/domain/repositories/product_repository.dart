import 'package:dartz/dartz.dart';

import '../entities/product.dart';
import '../entities/product_import.dart';
import '../../../../core/errors/failures.dart';

abstract class ProductRepository {
  /// Stream semua produk, auto-update saat data berubah.
  Stream<List<ProductEntity>> watchAllProducts();

  /// Stream produk berdasarkan kategori tertentu.
  Stream<List<ProductEntity>> watchProductsByCategory(int categoryId);

  /// Stream kategori untuk pilihan di form produk. Ikut di repository ini
  /// karena kategori bukan entitas yang dikelola sendiri — hanya kolom produk.
  Stream<List<CategoryEntity>> watchCategories();

  /// Id kategori bernama [name], dibuat kalau belum ada. Nama dicocokkan tanpa
  /// peka huruf besar/kecil, jadi pemilik tidak bisa membuat dua kategori yang
  /// hanya beda kapitalisasi (ADR-038).
  Future<Either<Failure, int>> findOrCreateCategory(String name);

  /// Stream produk yang paling sering terjual 30 hari terakhir, untuk daftar
  /// "Sering dibeli" di kasir. Hanya produk yang bisa dijual sekarang
  /// (aktif, stok ada) dan hanya dari transaksi lunas (ADR-050).
  Stream<List<ProductEntity>> watchFrequentProducts();

  /// Stream produk aktif yang stoknya <= batas per produk sendiri.
  Stream<List<ProductEntity>> watchLowStockProducts();

  Future<Either<Failure, List<ProductEntity>>> searchProducts(String keyword);

  Future<Either<Failure, ProductEntity?>> getProductByBarcode(String barcode);

  Future<Either<Failure, ProductEntity?>> getProductById(int id);

  Future<Either<Failure, int>> addProduct(NewProduct product);

  Future<Either<Failure, void>> updateProduct(ProductEntity product);

  Future<Either<Failure, void>> deleteProduct(int id);

  /// Barang masuk: stok naik + 1 baris `stock_movements`, atomik.
  Future<Either<Failure, void>> restock(int productId, int qty, {String? note});

  /// Koreksi ke hasil hitung fisik; ledger mencatat selisihnya.
  Future<Either<Failure, void>> adjustStock(
    int productId,
    int newStock, {
    String? note,
  });

  /// Menambahkan banyak produk hasil impor Excel dalam **satu** transaksi.
  ///
  /// Kategori dicari-atau-dibuat di transaksi yang sama, dan setiap produk
  /// ditulis lewat jalur stok awal yang mencatat `stock_movements`. Kalau satu
  /// baris gagal, tidak ada produk maupun ledger yang tertinggal.
  ///
  /// Baris yang barcode-nya sudah dipakai produk lain — atau muncul dua kali di
  /// [rows] — **dilewati** dan dilaporkan di [ImportSummary.skipped]. Produk
  /// lama tidak pernah diubah atau dihapus: impor hanya menambah (ADR-009,
  /// ADR-045).
  Future<Either<Failure, ImportSummary>> importProducts(
    List<ImportProductRow> rows,
  );
}
