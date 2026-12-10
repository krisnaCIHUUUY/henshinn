import 'package:material_ui/material_ui.dart';
import 'package:henshin/core/theme/app_color.dart';
import 'package:henshin/core/theme/app_radius.dart';
import 'package:henshin/core/theme/app_spacing.dart';
import 'package:henshin/core/theme/app_text_style.dart';

/// Panduan format kolom sebelum pemilik memilih file.
///
/// Tidak ada generator template: petunjuknya hidup di layar ini (spec), supaya
/// pemilik cukup menyiapkan file di Excel. Mengembalikan `true` lewat
/// `Navigator.pop` kalau pemilik memilih untuk melanjutkan ke pemilihan file.
class ProductImportSheet extends StatelessWidget {
  const ProductImportSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s4,
          AppSpacing.s2,
          AppSpacing.s4,
          AppSpacing.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColor.line,
                  borderRadius: AppRadius.fullAll,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              'Impor produk dari Excel',
              style: AppTextStyle.heading.copyWith(color: AppColor.ink),
            ),
            const SizedBox(height: AppSpacing.s1),
            Text(
              'File .xlsx, maksimal 5 MB dan 2.000 baris data.',
              style: AppTextStyle.label.copyWith(color: AppColor.inkMuted),
            ),
            const SizedBox(height: AppSpacing.s4),
            _Section(title: 'Kolom wajib', body: 'Nama, Harga Jual'),
            const SizedBox(height: AppSpacing.s3),
            _Section(
              title: 'Kolom opsional',
              body: 'Harga Modal, Stok, Kategori, Barcode, Ambang Stok',
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              'Kolom yang kosong memakai nilai bawaan: harga modal 0, stok 0, '
              'ambang stok 5, kategori Umum, tanpa barcode.',
              style: AppTextStyle.label.copyWith(color: AppColor.inkMuted),
            ),
            const SizedBox(height: AppSpacing.s2),
            Text(
              'Produk yang barcode-nya sudah ada dilewati, bukan ditimpa. '
              'Baris yang isinya bermasalah juga dilewati, jadi satu baris '
              'salah tidak membatalkan baris lainnya.',
              style: AppTextStyle.label.copyWith(color: AppColor.inkMuted),
            ),
            const SizedBox(height: AppSpacing.s6),
            SizedBox(
              width: double.infinity,
              height: AppSpacing.tapPrimary,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Pilih file Excel'),
              ),
            ),
            const SizedBox(height: AppSpacing.s1),
            SizedBox(
              width: double.infinity,
              height: AppSpacing.tapMin,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Batal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyle.bodyStrong.copyWith(color: AppColor.ink),
        ),
        const SizedBox(height: 2),
        Text(body, style: AppTextStyle.body.copyWith(color: AppColor.inkMuted)),
      ],
    );
  }
}
