# Aksi "Impor Excel" di layar Daftar Produk

Status: done
Type: task
Blocked by: 04, 05 (dan 02 bila prefactor dikerjakan)

## Yang dibangun

Alur lengkap dari sisi pemilik: tombol **Impor Excel** di layar Daftar Produk
→ PIN → pilih file `.xlsx` → progress yang memblokir saat file dibaca →
pratinjau (jumlah baris valid, daftar baris yang dilewati dengan nomor baris dan
alasannya) → konfirmasi → impor → ringkasan "N produk ditambahkan, M baris
dilewati".

Termasuk di tiket ini:

- **PIN diminta sebelum file dipilih**, konsisten `AGENTS.md` §6: impor bisa
  menulis harga modal banyak produk sekaligus.
- Ekstensi `.xlsx` divalidasi di dalam aplikasi, tidak bergantung pada filter
  pemilih file Android.
- Bantuan format kolom ditampilkan di layar sebagai panduan; tidak ada generator
  file template.
- Daftar produk tidak butuh refresh manual — stream reaktif yang sudah ada ikut
  memancarkan produk baru tanpa event bloc tambahan (ADR-028).
- Aksi ini milik layar produk, bukan alur kasir, jadi kasir harian tidak
  terganggu.
- Parsing berjalan di isolate supaya UI tidak tersendat pada file besar.

## Kriteria penerimaan

- [ ] Alur bisa didemokan di perangkat fisik dengan file Excel nyata.
- [ ] Membatalkan PIN berarti tidak ada file yang dibuka dan tidak ada data yang
      berubah.
- [ ] File bukan `.xlsx`, rusak, lebih dari 5 MB, atau kehilangan kolom wajib →
      pesan jelas dan tidak ada data yang berubah.
- [ ] Baris bermasalah tidak membatalkan baris valid; ringkasan akhir menyebut
      kedua angka.
- [ ] Widget test hanya untuk komponen UI murni tanpa database (ADR-012);
      perilaku impor sudah ditutup tiket 04 dan 05.
- [ ] `flutter analyze` dan `flutter test` hijau.

## Hasil implementasi

Selesai dan diverifikasi pemilik lewat kode + keluaran tes 2026-12-08. Satu
kriteria masih terbuka: demo di perangkat fisik dengan file `.xlsx` nyata.

- `lib/features/product/presentation/import_products_action.dart` memegang
  seluruh alur: panduan format (`ProductImportSheet`) → PIN → `FilePick.pick`
  (`xlsx` saja) → cek ukuran lewat `PlatformFile.length()` → baca + parse di
  isolate → pratinjau → impor → ringkasan. PIN selalu sebelum pemilih berkas.
- `ProductImportSheet` menampilkan kolom wajib/opsional, nilai bawaan, batas
  5 MB / 2.000 baris, dan peringatan barcode lama dilewati — tanpa generator
  template. `ProductImportPreviewDialog` + `ProductImportResultDialog` ada di
  `widgets/product_import_dialogs.dart`; ringkasan menggabungkan galat parser
  dan `ImportSummary.skipped` supaya satu angka "dilewati" cocok dengan daftar.
- Parsing memakai `compute` dengan fungsi tingkat atas `_parseProductXlsx`,
  jadi `ProductXlsxParser` **tidak** didaftarkan di DI. Klaim tiket 04 yang
  menyebut pendaftaran itu sudah dikoreksi di tiketnya.
- Dialog progress memblokir (`barrierDismissible: false` + `PopScope`), dan
  setiap `await` sesudahnya memeriksa `context.mounted` sebelum menutup dialog
  atau melanjutkan.
- Berkas >5 MB ditolak sebelum dibaca; `length()` yang `null` diteruskan dan
  parser tetap menjadi sumber kebenaran. Ekstensi diperiksa `FilePick`, bukan
  filter pemilih Android (ADR-060).
- Layar Produk mendapat tombol sekunder "Impor Excel" (`OutlinedButton`, flex 2)
  di samping "Tambah produk" (flex 3) dalam `SizedBox` bertinggi tetap, supaya
  slot `bottomNavigationBar` tidak memakan layar (ADR-051). Tidak ada event
  refresh baru — stream reaktif yang sudah ada memancarkan produk baru.
- `test/features/product/product_import_ui_test.dart` baru, **4 tes widget
  murni**: panduan format, pratinjau dengan galat bernomor, pratinjau tanpa
  baris valid (hanya "Tutup"), dan ringkasan gabungan. Alur PIN/picker/progress/
  impor tidak diuji di `testWidgets` (ADR-012).
- `flutter analyze` bersih; seluruh suite **239 tes** hijau (232 → 239: 3 tes
  repository tiket 05 + 4 tes widget ini).

