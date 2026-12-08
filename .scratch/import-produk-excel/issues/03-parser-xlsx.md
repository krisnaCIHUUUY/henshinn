# Parser file Excel: baris valid dan galat per baris

Status: done
Type: task
Blocked by: tidak ada — bisa mulai langsung

## Yang dibangun

Fungsi murni yang menerima bytes sebuah file `.xlsx` dan mengembalikan dua
daftar: baris yang lolos validasi, dan galat per nomor baris. Belum menyentuh
database maupun UI — tiket ini bisa didemokan lewat test saja.

Aturan yang harus dipenuhi (dari spec):

- Header bahasa Indonesia, tidak peka huruf besar/kecil. **Wajib:** `Nama`,
  `Harga Jual`. **Opsional:** `Harga Modal`, `Stok`, `Kategori`, `Barcode`,
  `Ambang Stok`. Kolom lain di luar daftar ini diabaikan.
- Kolom wajib hilang atau header tidak dikenali → **seluruh file ditolak**
  dengan pesan, bukan galat per baris.
- Uang selalu `int` rupiah: `Rp 10.000` dan `10.000` sama-sama dibaca `10000`.
  Nilai desimal atau teks yang bukan angka → galat baris, jangan dibulatkan
  diam-diam.
- Nilai bawaan saat kolom kosong: Harga Modal `0`, Stok `0`, Ambang Stok `5`,
  Kategori `Umum`, Barcode kosong → `null`. Status produk selalu aktif; gambar
  tidak diimpor.
- Baris yang kosong sepenuhnya diabaikan, tidak dihitung sebagai galat.
- Batas: file lebih dari 5 MB atau lebih dari 2.000 baris ditolak dengan pesan
  jelas. File rusak atau bukan `.xlsx` → pesan jelas, bukan exception mentah.
- Fungsi harus aman dijalankan di isolate: tanpa akses platform, UI, atau
  database.

## Dependensi

Belum ada paket pembaca `.xlsx` di proyek; `file_picker` sudah ada tapi hanya
memilih file. Pilih satu paket pembaca `.xlsx` **murni Dart** — kandidatnya
`excel` dan `xlsx`. Periksa status maintenance dan dukungan Android/isolate di
pub.dev sebelum mengunci versi, lalu catat pilihan beserta alasannya di ringkasan
akhir langkah. Catatan: context7 belum punya dokumentasi Dart untuk paket ini,
jadi pub.dev adalah sumbernya.

## Kriteria penerimaan

- [ ] Unit test murni tanpa database (pola `receipt_formatter_test.dart`),
      menutup minimal: header hilang, `Rp 10.000` → `10000`, desimal ditolak,
      baris kosong diabaikan, batas ukuran dan jumlah baris.
- [ ] Setiap galat membawa nomor baris asli seperti yang dilihat pemilik di
      spreadsheet.
- [ ] Tidak ada I/O file, akses database, atau dependensi UI di dalam parser.
- [ ] `flutter analyze` dan `flutter test` hijau.

## Hasil implementasi

Selesai dan diverifikasi pemilik 2026-12-01.

- `lib/features/product/data/parsers/product_xlsx_parser.dart` baru:
  `ProductXlsxParser.parse(Uint8List)` mengembalikan
  `Either<Failure, ParsedProductFile>` (baris valid + galat per baris). Tidak ada
  I/O file, database, platform, atau UI di dalamnya, jadi aman dipindah ke
  isolate kalau batas 5 MB dinaikkan.
- Paket pembaca: **`excel_plus ^2.29.3`**. `xlsx` tidak ada di pub.dev, `excel`
  4.0.6 menahan `xml <7` sementara `pdf 3.13.1` menuntut `xml ^7.0.1`, dan
  `spreadsheet_decoder` terkurung di `xml ^6.5.0`. `excel_plus` adalah fork
  aktif yang sudah memakai `xml ^7.0.1`. Context7 tidak punya dokumentasi Dart
  untuk paket ini, jadi API-nya diverifikasi ke sumber paket terpasang. Tercatat
  di ADR-062.
- Header: baris pertama yang berisi apa pun; tidak peka kapitalisasi dan spasi
  berlebih; kolom asing diabaikan; header kembar memakai yang paling kiri. Kolom
  wajib yang hilang menolak seluruh file, beda dari galat baris (ADR-064).
- Uang/kuantitas: `Rp 10.000` dan `10.000` → `10000`; `10.000,50` dan sel
  `DoubleCellValue` non-bulat ditolak per baris, tidak dibulatkan (ADR-063).
  Sel rumus memakai nilai cache; tanpa cache baris ditolak.
- `test/features/product/product_xlsx_parser_test.dart` baru, **17 tes murni**
  tanpa database, membangun file `.xlsx` sungguhan di memori dengan
  `Excel.createExcel()` lalu membacanya lewat `parse`. `flutter analyze` bersih
  dan seluruh suite hijau.

