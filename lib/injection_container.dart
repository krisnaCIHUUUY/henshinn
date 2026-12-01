import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:path_provider/path_provider.dart';

import 'package:henshin/core/database/app_database.dart';
import 'package:henshin/core/database/dao/category_dao.dart';
import 'package:henshin/core/database/dao/product_dao.dart';
import 'package:henshin/core/database/dao/report_dao.dart';
import 'package:henshin/core/database/dao/settings_dao.dart';
import 'package:henshin/core/database/dao/transaction_dao.dart';
import 'package:henshin/features/product/data/repositories/product_repository_impl.dart';
import 'package:henshin/features/product/data/parsers/product_xlsx_parser.dart';
import 'package:henshin/features/product/domain/repositories/product_repository.dart';
import 'package:henshin/features/product/domain/usecases/add_product.dart';
import 'package:henshin/features/product/domain/usecases/delete_product.dart';
import 'package:henshin/features/product/domain/usecases/find_or_create_category.dart';
import 'package:henshin/features/product/domain/usecases/get_product_by_barcode.dart';
import 'package:henshin/features/product/domain/usecases/import_products.dart';
import 'package:henshin/features/product/domain/usecases/update_product.dart';
import 'package:henshin/features/product/domain/usecases/watch_frequent_products.dart';
import 'package:henshin/features/product/presentation/bloc/product_bloc.dart';
import 'package:henshin/features/report/data/repositories/report_repository_impl.dart';
import 'package:henshin/features/report/domain/repositories/report_repository.dart';
import 'package:henshin/features/setting/data/repositories/backup_repository_impl.dart';
import 'package:henshin/features/setting/data/repositories/pin_repository_impl.dart';
import 'package:henshin/features/setting/data/repositories/settings_repository_impl.dart';
import 'package:henshin/features/setting/domain/repositories/backup_repository.dart';
import 'package:henshin/features/setting/domain/repositories/settings_repository.dart';
import 'package:henshin/features/transaction/data/repositories/transaction_repository_impl.dart';
import 'package:henshin/features/transaction/data/services/pdf_printer_service.dart';
import 'package:henshin/features/transaction/domain/services/printer_service.dart';
import 'package:henshin/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:henshin/features/transaction/domain/usecases/create_sale.dart';
import 'package:henshin/features/transaction/presentation/bloc/cart_bloc.dart';
import 'package:henshin/features/setting/domain/repositories/pin_repository.dart';
import 'package:henshin/features/setting/domain/usecases/has_pin.dart';
import 'package:henshin/features/setting/domain/usecases/set_pin.dart';
import 'package:henshin/features/setting/domain/usecases/verify_pin.dart';
import 'package:henshin/features/setting/presentation/bloc/pin_bloc.dart';

final sl = GetIt.instance;

/// Dipanggil sekali di `main()` sebelum `runApp`.
/// DAO/repository/usecase lain didaftarkan saat fiturnya digarap, bukan di sini.
void initDependencies() {
  // ===== core =====
  sl.registerLazySingleton<AppDatabase>(
    () => AppDatabase(
      driftDatabase(
        name: 'henshin',
        native: const DriftNativeOptions(
          // support dir, bukan documents dir: tidak terekspos ke file manager user
          databaseDirectory: getApplicationSupportDirectory,
        ),
      ),
    ),
    // Supaya `sl.reset()` benar-benar menutup file DB-nya (dipakai tes).
    dispose: (database) => database.close(),
  );
  sl.registerLazySingleton<ProductDao>(() => ProductDao(sl()));
  sl.registerLazySingleton<CategoryDao>(() => CategoryDao(sl()));
  sl.registerLazySingleton<TransactionDao>(() => TransactionDao(sl()));
  sl.registerLazySingleton<SettingsDao>(() => SettingsDao(sl()));
  sl.registerLazySingleton<ReportDao>(() => ReportDao(sl()));

  // ===== product =====
  sl.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<AddProduct>(() => AddProduct(sl()));
  sl.registerLazySingleton<UpdateProduct>(() => UpdateProduct(sl()));
  sl.registerLazySingleton<DeleteProduct>(() => DeleteProduct(sl()));
  sl.registerLazySingleton<GetProductByBarcode>(
    () => GetProductByBarcode(sl()),
  );
  sl.registerLazySingleton<FindOrCreateCategory>(
    () => FindOrCreateCategory(sl()),
  );
  sl.registerLazySingleton<WatchFrequentProducts>(
    () => WatchFrequentProducts(sl()),
  );
  sl.registerLazySingleton<ImportProducts>(() => ImportProducts(sl()));
  sl.registerLazySingleton<ProductXlsxParser>(() => const ProductXlsxParser());
  sl.registerFactory<ProductBloc>(
    () => ProductBloc(
      repository: sl(),
      addProduct: sl(),
      updateProduct: sl(),
      deleteProduct: sl(),
    ),
  );

  // ===== transaction =====
  sl.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(sl(), sl()),
  );
  // Selama printer thermal belum ada, PDF/share yang jadi implementasinya
  // (PRD §2.8). Tukar baris ini saat impl ESC/POS siap — lihat ADR-023.
  sl.registerLazySingleton<PrinterService>(() => PdfPrinterService());
  sl.registerLazySingleton<CreateSale>(() => CreateSale(sl()));
  // factory, tapi dibuat sekali saja di main.dart — umurnya seumur aplikasi
  // supaya keranjang bertahan saat pindah tab (ADR-048).
  sl.registerFactory<CartBloc>(() => CartBloc(createSale: sl()));

  // ===== report =====
  sl.registerLazySingleton<ReportRepository>(() => ReportRepositoryImpl(sl()));

  // ===== setting =====
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl()),
  );
  // AppDatabase + SettingsDao: VACUUM INTO jalan di koneksi yang sama dengan
  // aplikasi, lalu `lastBackupAt` ditulis setelah share sheet.
  sl.registerLazySingleton<BackupRepository>(
    () => BackupRepositoryImpl(sl(), sl()),
  );

  // ===== setting / PIN =====
  // Opsi Android default v10: RSA OAEP + AES-GCM lewat keystore.
  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );
  sl.registerLazySingleton<PinRepository>(() => PinRepositoryImpl(sl()));
  sl.registerLazySingleton<HasPin>(() => HasPin(sl()));
  sl.registerLazySingleton<SetPin>(() => SetPin(sl()));
  sl.registerLazySingleton<VerifyPin>(() => VerifyPin(sl()));
  sl.registerFactory<PinBloc>(
    () =>
        PinBloc(repository: sl(), hasPin: sl(), setPin: sl(), verifyPin: sl()),
  );
}
