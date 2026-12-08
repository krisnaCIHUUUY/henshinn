# ImportProducts: semua baris valid masuk dalam satu transaksi

Status: done
Type: task
Blocked by: 03

## Yang dibangun

Use case `ImportProducts` di lapisan domain yang menerima hasil parse lalu
menambahkan produknya. Semua baris valid masuk dalam **satu transaksi
database**: kalau satu insert gagal, tidak ada produk yang tertinggal setengah
dan tidak ada baris ledger yatim.

Termasuk di tiket ini:

- Kategori dari file dibuat kalau belum ada, dicocokkan tanpa peka kapitalisasi
  sehingga `sembako` dan `Sembako` tidak jadi dua kategori (ADR-038).
- Stok awal **selama bukan nol** menulis **tepat satu** baris
  `stock_movements` per produk (ADR-011) — bukan lewat jalur yang mengubah stok
  tanpa menulis ledger. Stok 0 tidak menulis baris, sama seperti `addProduct`
  manual: menambah 0 bukan perubahan stok.
- Hasil pemanggilan membawa jumlah produk yang ditambahkan beserta daftar baris
  yang dilewati dan alasannya.

Konsekuensi teknis yang perlu diketahui sejak awal: satu transaksi untuk banyak
baris berarti repository produk mendapat operasi batch baru. Interface-nya
berubah, sehingga **dua fake repository di test ikut diperbarui**
(`_FakeProductRepository` pada test profit-lock laporan dan test layout kasir).
Ini bukan kejutan — Graphify mencatat blast radius `ProductRepository` mencakup
11 use case, `ProductBloc`, implementasinya, dan dua fake tersebut.

## Kriteria penerimaan

- [ ] Test di seam repository memakai Drift in-memory (ADR-012): N baris valid
      menghasilkan N produk dalam satu transaksi.
- [ ] Setiap produk baru dengan stok awal bukan nol menghasilkan tepat satu
      baris ledger stok; stok 0 tidak menulis baris (sama seperti `addProduct`).
- [ ] Kategori baru terbentuk; kolom kategori kosong memakai `Umum`; beda
      kapitalisasi tidak memecah kategori.
- [ ] Kegagalan di tengah transaksi → tidak ada produk dan tidak ada baris
      ledger yang tersisa (rollback penuh, bukan sebagian).
- [ ] `flutter analyze` bersih dan seluruh test suite hijau, termasuk dua fake
      yang diperbarui.

## Koreksi saat implementasi

Kalimat "tepat satu baris per produk" di atas semula terbaca mencakup stok 0.
Pemilik memutuskan 2026-12-01: stok 0 **tidak** menulis baris ledger, mengikuti
`ProductDao.addProduct` dan ADR-011 ("setiap *perubahan* stok"). Menulis `in 0`
hanya menambah noise dan membuat impor berbeda dari pembuatan produk manual.
Perilaku ini dikunci oleh `test/features/product/import_products_test.dart`.

Catatan lain: dua `_FakeProductRepository` yang disebut di atas ternyata
**tidak perlu diubah** — keduanya `extends Fake`, yang punya `noSuchMethod`,
jadi penambahan method di interface tidak memecahkannya. `flutter analyze`
membuktikannya.

## Hasil implementasi

Selesai dan diverifikasi pemilik 2026-12-01.

- `ProductRepository.importProducts(List<ImportProductRow>)` baru di interface,
  diimplementasikan `ProductRepositoryImpl` dengan **satu** transaksi Drift:
  validasi bentuk baris dijalankan sebelum transaksi dibuka, kategori
  dicari-atau-dibuat di dalamnya (`CategoryDao.findOrCreateCategory`), lalu tiap
  produk ditulis lewat `ProductDao.addProduct` — jalur stok awal yang sudah
  mencatat ledger, jadi tidak ada jalan kedua untuk mengubah stok.
- `ProductDao.runInTransaction<T>` ditambahkan sebagai pembungkus tipis
  `transaction()`, supaya maksud "semua tulisan dalam satu transaksi" terbaca di
  repository. Drift menyimpan transaksi di Zone, jadi DAO lain yang memakai
  database yang sama ikut di dalamnya.
- Kategori kosong → `Umum`; `sembako`/`Sembako` jadi satu kategori. Kalau satu
  baris gagal (`UNIQUE` barcode, misalnya), produk, ledger, **dan** kategori
  baru ikut dibatalkan — diuji dengan barcode kembar dan kategori baru.
- `ImportProducts` terdaftar di DI (`sl.registerLazySingleton`). `ProductXlsxParser`
  **tidak** didaftarkan: tiket 06 memanggilnya dari fungsi tingkat atas untuk
  `compute`, yang tidak bisa memakai get_it di dalam isolate.
- `test/features/product/import_products_test.dart` baru, **5 tes** di seam
  repository dengan Drift in-memory (ADR-012): 3 baris → 3 produk + 2 baris
  ledger (stok 0 tidak menulis baris), kategori baru/kapitalisasi/`Umum`,
  rollback penuh, galat membawa nomor baris, daftar kosong ditolak.
- `flutter analyze` bersih; seluruh suite **232 tes** hijau (210 lama + 17
  parser + 5 impor). Layar impor belum ada — tiket 06.

