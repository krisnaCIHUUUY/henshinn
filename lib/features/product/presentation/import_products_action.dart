import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:henshin/core/errors/failures.dart';
import 'package:henshin/core/theme/app_color.dart';
import 'package:henshin/core/theme/app_spacing.dart';
import 'package:henshin/core/utils/file_pick.dart';
import 'package:henshin/features/product/data/parsers/product_xlsx_parser.dart';
import 'package:henshin/features/product/domain/entities/product_import.dart';
import 'package:henshin/features/product/domain/usecases/import_products.dart';
import 'package:henshin/features/product/presentation/widgets/product_import_dialogs.dart';
import 'package:henshin/features/product/presentation/widgets/product_import_sheet.dart';
import 'package:henshin/features/setting/presentation/pin_gate.dart';
import 'package:henshin/injection_container.dart';

/// Titik masuk `compute`. Harus fungsi tingkat atas/statis: closure yang
/// menangkap `BuildContext` atau get_it tidak bisa dikirim ke isolate.
///
/// Parser tetap murni (ADR-064) — isolatenya hanya memisahkan pekerjaan berat
/// dari frame UI, bukan menambah akses file/database di parser.
Either<Failure, ParsedProductFile> _parseProductXlsx(Uint8List bytes) =>
    const ProductXlsxParser().parse(bytes);

/// Alur impor produk dari sisi pemilik, dari layar Daftar Produk:
/// PIN → pilih `.xlsx` → baca + parse di isolate → pratinjau → impor → ringkasan.
///
/// PIN diminta **sebelum** pemilih file dibuka (AGENTS §6): impor bisa menulis
/// harga modal banyak produk sekaligus. Parsing dan penulisan sama-sama
/// memblokir layar dengan progress, karena file bisa berisi ratusan baris.
abstract final class ImportProductsAction {
  static Future<void> run(BuildContext context) async {
    final wantsFile = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.surface,
      builder: (_) => const ProductImportSheet(),
    );
    if (wantsFile != true || !context.mounted) return;

    if (!await PinGate.require(
      context,
      reason: 'Diperlukan untuk impor produk',
    )) {
      return;
    }
    if (!context.mounted) return;

    // Ekstensi diperiksa `FilePick`, bukan filter pemilih file Android: filter
    // itu bisa diabaikan file explorer bawaan HP (ADR-060).
    final picked = await FilePick.pick(
      context,
      dialogTitle: 'Pilih file Excel produk',
      allowedExtensions: const ['xlsx'],
    );
    if (picked == null || !context.mounted) return;

    // Dicek sebelum dibaca supaya berkas raksasa tidak masuk ke memori dulu;
    // parser tetap memeriksa angka yang sama sebagai sumber kebenaran.
    // `length()` — bukan `size` seperti versi file_picker lama — dan boleh
    // `null` kalau penyedia file tidak melaporkannya.
    final size = await picked.length();
    if (!context.mounted) return;
    if (size != null && size > maxProductImportBytes) {
      await _showError(
        context,
        'File terlalu besar',
        'Ukuran file lebih dari 5 MB. Perkecil file lalu coba lagi.',
      );
      return;
    }

    _showBlockingProgress(context, 'Membaca file Excel');
    final Either<Failure, ParsedProductFile> parsedResult;
    try {
      final bytes = await FilePick.readBytes(picked);
      parsedResult = await compute(
        _parseProductXlsx,
        bytes,
        debugLabel: 'impor-produk-xlsx',
      );
    } catch (e) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!context.mounted) return;
      await _showError(context, 'File tidak bisa dibaca', '$e');
      return;
    }
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    if (!context.mounted) return;

    Failure? parseFailure;
    ParsedProductFile? parsed;
    parsedResult.fold(
      (failure) => parseFailure = failure,
      (file) => parsed = file,
    );
    if (parseFailure != null) {
      await _showError(
        context,
        'File tidak bisa dipakai',
        parseFailure!.message,
      );
      return;
    }

    final file = parsed!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ProductImportPreviewDialog(
        validCount: file.rows.length,
        errors: file.errors,
      ),
    );
    if (confirmed != true || !context.mounted) return;

    _showBlockingProgress(context, 'Menambahkan produk');
    final Either<Failure, ImportSummary> importResult;
    try {
      importResult = await sl<ImportProducts>()(file.rows);
    } catch (e) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!context.mounted) return;
      await _showError(context, 'Impor gagal', '$e');
      return;
    }
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    if (!context.mounted) return;

    Failure? importFailure;
    ImportSummary? summary;
    importResult.fold(
      (failure) => importFailure = failure,
      (result) => summary = result,
    );
    if (importFailure != null) {
      await _showError(context, 'Impor gagal', importFailure!.message);
      return;
    }

    final done = summary!;
    // Galat baris dari parser dan baris yang dilewati repository (barcode)
    // disatukan di satu daftar supaya angka "dilewati" cocok dengan isinya.
    final skipped = <ImportSkippedRow>[
      for (final error in file.errors)
        ImportSkippedRow(rowNumber: error.rowNumber, reason: error.message),
      ...done.skipped,
    ];

    await showDialog<void>(
      context: context,
      builder: (_) => ProductImportResultDialog(
        addedCount: done.addedCount,
        skipped: skipped,
      ),
    );
  }

  static void _showBlockingProgress(BuildContext context, String message) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: AppSpacing.s4),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _showError(
    BuildContext context,
    String title,
    String message,
  ) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }
}
