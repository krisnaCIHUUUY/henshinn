import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:henshin/features/product/domain/entities/product_import.dart';
import 'package:henshin/features/product/presentation/widgets/product_import_dialogs.dart';
import 'package:henshin/features/product/presentation/widgets/product_import_sheet.dart';

/// Komponen UI murni saja — tanpa database, stream, atau get_it (ADR-012).
/// Perilaku impor sendiri ditutup `import_products_test.dart`.
void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('panduan format menyebut kolom wajib, opsional, dan batas file', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const ProductImportSheet()));

    expect(find.text('Impor produk dari Excel'), findsOneWidget);
    expect(find.text('Nama, Harga Jual'), findsOneWidget);
    expect(
      find.text('Harga Modal, Stok, Kategori, Barcode, Ambang Stok'),
      findsOneWidget,
    );
    expect(find.textContaining('maksimal 5 MB'), findsOneWidget);
    expect(find.text('Pilih file Excel'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
  });

  testWidgets('pratinjau menyebut baris valid dan galat per nomor baris', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const ProductImportPreviewDialog(
          validCount: 2,
          errors: [
            ImportRowError(
              rowNumber: 4,
              message: 'Harga Jual harus angka bulat rupiah',
            ),
          ],
        ),
      ),
    );

    expect(find.text('2 baris siap ditambahkan.'), findsOneWidget);
    expect(find.text('1 baris bermasalah dan akan dilewati:'), findsOneWidget);
    expect(
      find.text('Baris 4 — Harga Jual harus angka bulat rupiah'),
      findsOneWidget,
    );
    expect(find.text('Impor 2 produk'), findsOneWidget);
  });

  testWidgets('pratinjau tanpa baris valid hanya menawarkan tutup', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const ProductImportPreviewDialog(
          validCount: 0,
          errors: [ImportRowError(rowNumber: 2, message: 'Nama wajib diisi')],
        ),
      ),
    );

    expect(find.text('Tidak ada baris yang bisa diimpor.'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);
    expect(find.textContaining('Impor '), findsNothing);
  });

  testWidgets('ringkasan menyebut jumlah produk dan baris yang dilewati', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const ProductImportResultDialog(
          addedCount: 3,
          skipped: [
            ImportSkippedRow(
              rowNumber: 2,
              reason: 'Barcode A-1 sudah ada di database',
            ),
            ImportSkippedRow(
              rowNumber: 5,
              reason: 'Barcode A-2 kembar di dalam file',
            ),
          ],
        ),
      ),
    );

    expect(
      find.text('3 produk ditambahkan, 2 baris dilewati.'),
      findsOneWidget,
    );
    expect(
      find.text('Baris 2 — Barcode A-1 sudah ada di database'),
      findsOneWidget,
    );
    expect(
      find.text('Baris 5 — Barcode A-2 kembar di dalam file'),
      findsOneWidget,
    );
    expect(find.text('Selesai'), findsOneWidget);
  });
}
