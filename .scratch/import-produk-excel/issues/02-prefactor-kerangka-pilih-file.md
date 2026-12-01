# Prefactor: satu kerangka pilih-file untuk restore dan impor

Status: done
Type: task
Blocked by: tidak ada — bisa mulai langsung

Prefactor ini **opsional**. Kalau ekstraksinya mulai menyentuh logika PIN,
validasi isi backup, atau penggantian database, hentikan dan laporkan ke pemilik
— nilainya tidak sepadan dengan risiko regresi pada alur yang menghapus data
pengguna.

## Yang dibangun

Alur restore backup sudah punya urutan yang benar dan terbukti: minta PIN → buka
pemilih file → validasi ekstensi sendiri (filter pemilih di Android sering
diabaikan) → baca bytes langsung dari file yang dipilih, tanpa butuh path di
disk → progress yang memblokir interaksi → dialog hasil. Impor produk butuh
urutan yang persis sama.

Ekstrak bagian **pemilihan file + validasi ekstensi + pembacaan bytes** menjadi
satu helper yang dipakai bersama. Helper itu tidak tahu apa pun tentang produk
atau tentang backup — ia hanya menyerahkan bytes (atau alasan penolakan) ke
pemanggilnya.

Perilaku restore tidak boleh berubah sama sekali. Impor produk (tiket 06)
memakai helper yang sama.

## Kriteria penerimaan

- [ ] Restore backup berperilaku identik: PIN tetap diminta lebih dulu, file
      yang bukan berkas backup tetap ditolak, progress tetap memblokir.
- [ ] Test restore yang sudah ada tetap hijau tanpa diubah.
- [ ] Helper baru tidak bergantung pada konsep produk maupun backup.
- [ ] Tidak ada perubahan perilaku yang terlihat oleh pengguna.
- [ ] `flutter analyze` dan `flutter test` hijau.

## Hasil implementasi

Selesai dan diverifikasi pemilik 2026-12-01 — pemilihan berkas berjalan tanpa
efek samping.

- `lib/core/utils/file_pick.dart` baru: `FilePick.pick()` membungkus
  `FilePicker.pickFile` (static di `file_picker` 13.3.2), memeriksa ekstensi bila
  pemanggil menyebutkannya, dan menampilkan pesan penolakan.
  `FilePick.readBytes()` disiapkan untuk pemakai tiket 06.
- `RestoreAction` memakai `FilePick.pick` **tanpa** daftar ekstensi. Perilaku
  tidak berubah: berkas backup boleh bernama apa saja dan isinya tetap
  divalidasi `BackupRepository.validate`. Urutan PIN → pilih → konfirmasi →
  progress tidak disentuh.
- Belum ada tes baru. Tiket hanya menuntut tes restore yang ada tetap hijau, dan
  `RestoreAction` memang belum punya tes (lihat utang teknis di
  `docs/progress.md`). Jumlah tes tetap 210.
- `flutter analyze` bersih, seluruh suite hijau.

Catatan untuk tiket 06: klaim di badan tiket bahwa restore "memvalidasi ekstensi
sendiri" tidak akurat — restore tidak pernah memeriksa ekstensi, hanya isi
berkas. Karena itu `allowedExtensions` dibuat opsional, bukan wajib. Tercatat di
ADR-060.
