import 'package:material_ui/material_ui.dart';
import 'package:henshin/core/theme/app_color.dart';
import 'package:henshin/core/theme/app_spacing.dart';
import 'package:henshin/core/theme/app_text_style.dart';
import 'package:henshin/features/product/domain/entities/product_import.dart';

/// Pratinjau sebelum impor dijalankan: berapa baris valid, dan baris mana yang
/// sudah pasti akan dilewati karena isinya bermasalah.
///
/// Barcode kembar belum bisa diketahui di sini — pemeriksaannya terjadi di
/// dalam transaksi impor (tiket 05) — jadi dialog ini hanya menjanjikan apa
/// yang datang dari parser. `Navigator.pop(true)` berarti pemilik menyetujui.
class ProductImportPreviewDialog extends StatelessWidget {
  const ProductImportPreviewDialog({
    super.key,
    required this.validCount,
    required this.errors,
  });

  final int validCount;
  final List<ImportRowError> errors;

  String get _summary {
    if (validCount > 0) return '$validCount baris siap ditambahkan.';
    if (errors.isNotEmpty) return 'Tidak ada baris yang bisa diimpor.';
    return 'File tidak berisi baris data.';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pratinjau impor'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _summary,
                style: AppTextStyle.bodyStrong.copyWith(color: AppColor.ink),
              ),
              if (errors.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s1),
                Text(
                  '${errors.length} baris bermasalah dan akan dilewati:',
                  style: AppTextStyle.label.copyWith(color: AppColor.inkMuted),
                ),
                const SizedBox(height: AppSpacing.s2),
                _RowList(
                  rows: [
                    for (final error in errors)
                      (rowNumber: error.rowNumber, text: error.message),
                  ],
                ),
              ] else ...[
                const SizedBox(height: AppSpacing.s1),
                Text(
                  'Tidak ada baris bermasalah.',
                  style: AppTextStyle.label.copyWith(color: AppColor.inkMuted),
                ),
              ],
              if (validCount > 0) ...[
                const SizedBox(height: AppSpacing.s3),
                Text(
                  'Baris dengan barcode yang sudah ada di produk lama akan '
                  'dilewati saat impor.',
                  style: AppTextStyle.label.copyWith(color: AppColor.inkMuted),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        if (validCount > 0)
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Impor $validCount produk'),
          )
        else
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Tutup'),
          ),
      ],
    );
  }
}

/// Ringkasan setelah impor: berapa produk masuk, dan baris mana yang dilewati.
/// [skipped] menggabungkan galat parser dan baris yang dilewati karena
/// barcode-nya sudah ada, jadi satu angka "dilewati" di judul cocok dengan
/// daftarnya.
class ProductImportResultDialog extends StatelessWidget {
  const ProductImportResultDialog({
    super.key,
    required this.addedCount,
    required this.skipped,
  });

  final int addedCount;
  final List<ImportSkippedRow> skipped;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Impor selesai'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$addedCount produk ditambahkan, ${skipped.length} baris '
                'dilewati.',
                style: AppTextStyle.bodyStrong.copyWith(color: AppColor.ink),
              ),
              if (skipped.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s3),
                Text(
                  'Baris yang dilewati:',
                  style: AppTextStyle.label.copyWith(color: AppColor.inkMuted),
                ),
                const SizedBox(height: AppSpacing.s2),
                _RowList(
                  rows: [
                    for (final row in skipped)
                      (rowNumber: row.rowNumber, text: row.reason),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Selesai'),
        ),
      ],
    );
  }
}

/// Daftar bernomor baris dengan tinggi terbatas.
///
/// `ListView.builder`, bukan `Column`: satu file boleh punya sampai 2.000 baris
/// bermasalah, dan membangun semuanya sekaligus membuat dialog berat sebelum
/// bisa dibaca.
class _RowList extends StatelessWidget {
  const _RowList({required this.rows});

  final List<({int rowNumber, String text})> rows;

  @override
  Widget build(BuildContext context) {
    final height = (rows.length * 44.0).clamp(44.0, 200.0).toDouble();
    return SizedBox(
      height: height,
      child: ListView.builder(
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
            child: Text(
              'Baris ${row.rowNumber} — ${row.text}',
              style: AppTextStyle.label.copyWith(color: AppColor.ink),
            ),
          );
        },
      ),
    );
  }
}
