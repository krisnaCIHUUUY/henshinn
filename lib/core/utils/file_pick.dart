import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Membuka pemilih berkas sistem dan menolak berkas yang ekstensinya tidak
/// diharapkan.
///
/// Satu tempat untuk restore backup dan impor produk, supaya aturan "berkas
/// yang salah tidak pernah sampai ke pemroses" tidak ditulis dua kali.
///
/// Ekstensi diperiksa di sini, bukan diserahkan ke pemilih berkas:
/// `allowedExtensions` hanya berlaku untuk `FileType.custom`, dan di Android
/// filternya dikerjakan file explorer bawaan HP yang sering mengabaikannya.
/// Pemeriksaan ini hanya menolak lebih awal — pemanggil tetap wajib memvalidasi
/// isi berkasnya.
///
/// Butuh `BuildContext` karena penolakan ditampilkan sebagai pesan; tanpa itu
/// setiap pemanggil mengulang pesan yang sama.
abstract final class FilePick {
  /// `null` kalau pemilik membatalkan dialog atau berkasnya ditolak karena
  /// ekstensi. `allowedExtensions` kosong berarti semua berkas diterima.
  static Future<PlatformFile?> pick(
    BuildContext context, {
    required String dialogTitle,
    List<String> allowedExtensions = const <String>[],
  }) async {
    final picked = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: FileType.any,
    );
    if (picked == null) return null;

    if (allowedExtensions.isNotEmpty &&
        !_isAllowed(picked.name, allowedExtensions)) {
      if (context.mounted) {
        final expected = allowedExtensions
            .map((extension) => extension.toUpperCase())
            .join(' atau ');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'File "${picked.name}" tidak bisa dipakai. Pilih file $expected.',
            ),
          ),
        );
      }
      return null;
    }
    return picked;
  }

  /// Seluruh isi berkas sebagai bytes. Dipakai impor, yang mengolah isinya di
  /// memori. Restore **tidak** memakainya: berkas backup bisa besar, jadi ia
  /// menyalinnya ke disk lewat stream.
  static Future<Uint8List> readBytes(PlatformFile file) => file.readAsBytes();

  static bool _isAllowed(String name, List<String> allowedExtensions) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return false;
    final extension = name.substring(dot + 1).toLowerCase();
    return allowedExtensions.any((a) => a.toLowerCase() == extension);
  }
}
