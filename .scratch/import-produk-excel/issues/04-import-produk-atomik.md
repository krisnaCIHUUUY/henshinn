# ImportProducts: semua baris valid masuk dalam satu transaksi

Status: ready-for-agent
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
- Stok awal menulis **tepat satu** baris `stock_movements` per produk (ADR-011)
  — bukan lewat jalur yang mengubah stok tanpa menulis ledger.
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
- [ ] Setiap produk baru menghasilkan tepat satu baris ledger stok.
- [ ] Kategori baru terbentuk; kolom kategori kosong memakai `Umum`; beda
      kapitalisasi tidak memecah kategori.
- [ ] Kegagalan di tengah transaksi → tidak ada produk dan tidak ada baris
      ledger yang tersisa (rollback penuh, bukan sebagian).
- [ ] `flutter analyze` bersih dan seluruh test suite hijau, termasuk dua fake
      yang diperbarui.
