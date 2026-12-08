# Barcode kembar dilewati, bukan ditimpa

Status: done
Type: task
Blocked by: 04

## Yang dibangun

Aturan barcode saat impor. Barcode dipangkas lebih dulu; kosong berarti `null`.
Kalau barcode sudah dipakai produk lain di database **atau** muncul dua kali di
dalam file yang sama, baris itu dilewati dan dilaporkan beserta alasannya.

Produk lama tidak pernah diubah dan tidak pernah dihapus — impor hanya
menambah. Ini melanjutkan dua keputusan yang sudah ada: barcode unik lewat index
(ADR-009) dan produk yang pernah terjual tidak boleh dirusak riwayatnya
(ADR-045).

Akibat yang harus terbukti: file yang sama boleh diimpor dua kali. Pada
percobaan kedua, baris ber-barcode dilewati dengan aman dan produk hasil impor
pertama tetap utuh apa adanya.

## Kriteria penerimaan

- [ ] Barcode kembar di dalam satu file: baris kedua dilewati dan dilaporkan,
      baris pertama tetap masuk.
- [ ] Barcode yang sudah ada di database: baris dilewati, dan produk lama tidak
      berubah sama sekali — nama, harga jual, harga modal, stok, dan barcode
      identik seperti sebelum impor.
- [ ] Mengimpor ulang file yang sama tidak menambah produk baru dari baris
      ber-barcode dan tidak merusak data.
- [ ] Baris tanpa barcode tidak ikut terlempar oleh aturan ini.
- [ ] Laporan alasan membedakan "barcode sudah ada di database" dari "barcode
      kembar di dalam file".

## Hasil implementasi

Selesai dan diverifikasi pemilik 2026-12-08. Aturan lengkapnya dicatat di
**ADR-067**.

- `ProductRepositoryImpl.importProducts` memeriksa barcode per baris **di dalam**
  transaksi impor. Barcode dipangkas lebih dulu; kosong berarti `null` dan tidak
  ikut aturan. `getProductByBarcode` sengaja tidak menyaring `isActive`: produk
  nonaktif tetap menempati index unik, jadi membiarkannya lolos hanya akan gagal
  di SQLite tanpa nomor baris.
- Dua alasan dibedakan: `Barcode X sudah ada di database` dan
  `Barcode X kembar di dalam file (sudah dipakai baris N)`. Baris pertama yang
  memakai barcode tetap masuk; baris yang dilewati tidak membuat kategori dan
  tidak menulis ledger, jadi berkas yang seluruh barisnya duplikat tidak
  meninggalkan kategori kosong.
- `ImportSummary.skipped` sekarang benar-benar berisi. Produk lama tidak pernah
  diubah atau dihapus, jadi impor ulang berkas yang sama aman.
- `test/features/product/import_products_test.dart` 5 → **8 tes**: barcode
  kembar di dalam berkas (baris pertama masuk, kedua dilewati dengan nomor baris
  pertama), barcode yang sudah ada (produk lama identik: nama, harga jual,
  modal, stok, barcode), dan impor ulang. Tes rollback ditulis ulang memakai
  trigger SQLite `RAISE(ABORT)` karena barcode kembar tidak lagi memaksa
  transaksi gagal.
- `flutter analyze` bersih; seluruh suite **239 tes** hijau.

