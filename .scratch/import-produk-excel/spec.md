# Impor data produk dari file Excel

Status: ready-for-agent

Hasil sesi `/to-spec`. Diminta pemilik karena daftar produknya sudah ada di
spreadsheet dan menginput satu per satu lewat form produk terlalu lama.
Fitur ini **membalik** keputusan PRD §1.4 (baris 117: import CSV di luar scope)
dan PRD baris 264 (script seed sekali pakai, tanpa fitur import di aplikasi) —
pemilik memutuskan lanjut dan aturan lama diganti saat eksekusi.

## Masalah

Pemilik toko sudah menyiapkan daftar produk lengkap (nama, harga, stok,
kategori, barcode) di spreadsheet, tapi aplikasi hanya menerima input satu per
satu lewat form produk. Dengan ratusan produk, penginputan manual itu lambat,
melelahkan, dan rawan salah ketik — padahal datanya sudah rapi di file Excel.

## Solusi

Pemilik memilih file `.xlsx` dari HP-nya lewat layar Daftar Produk (dengan PIN
dulu), aplikasi membaca isinya, menampilkan pratinjau — berapa baris valid,
berapa baris yang dilewati dan mengapa — lalu menambahkan semua produk valid
sekaligus dalam satu transaksi. Produk yang sudah ada tidak pernah disentuh;
impor hanya menambah.

## User story

1. Sebagai pemilik, saya ingin memilih file Excel dari penyimpanan HP saya, supaya data yang sudah saya siapkan di spreadsheet bisa langsung dipakai.
2. Sebagai pemilik, saya ingin diminta PIN sebelum impor berjalan, karena impor bisa menulis harga modal banyak produk sekaligus.
3. Sebagai pemilik, saya ingin melihat contoh format kolom yang diterima di dalam aplikasi, supaya saya tahu cara menyiapkan file tanpa menebak-nebak.
4. Sebagai pemilik, saya ingin kolom wajib hanya "Nama" dan "Harga Jual", supaya kolom lain boleh dikosongkan.
5. Sebagai pemilik, saya ingin kolom opsional (Harga Modal, Stok, Kategori, Barcode, Ambang Stok) punya nilai bawaan yang wajar bila dikosongkan, supaya file sederhana tetap bisa diimpor.
6. Sebagai pemilik, saya ingin melihat jumlah baris valid dan jumlah baris yang dilewati sebelum impor dieksekusi, supaya saya tidak mengimpor data yang saya tahu salah.
7. Sebagai pemilik, saya ingin setiap baris yang dilewati disertai nomor baris dan alasannya, supaya saya bisa memperbaiki file Excel lalu mengimpor ulang.
8. Sebagai pemilik, saya ingin baris yang salah tidak membatalkan seluruh impor, supaya satu baris rusak tidak menggagalkan ratusan baris benar.
9. Sebagai pemilik, saya ingin semua baris valid dimasukkan dalam satu transaksi, supaya kegagalan di tengah jalan tidak meninggalkan setengah data.
10. Sebagai pemilik, saya ingin produk dengan barcode yang sama dengan produk lama dilewati, bukan menimpanya, supaya data penjualan dan stok lama tidak berubah.
11. Sebagai pemilik, saya ingin barcode yang kembar di dalam satu file juga terdeteksi, supaya tidak ada dua produk baru yang bentrok.
12. Sebagai pemilik, saya ingin nama kategori di spreadsheet otomatis dibuat bila belum ada, supaya saya tidak perlu membuat kategori dulu satu per satu.
13. Sebagai pemilik, saya ingin kategori yang beda hanya kapitalisasi tidak terpecah jadi dua, supaya daftar kategori tetap rapi.
14. Sebagai pemilik, saya ingin stok awal dari file tercatat di riwayat stok seperti barang masuk biasa, supaya laporan stok tetap jujur.
15. Sebagai pemilik, saya ingin nilai uang "Rp 10.000" atau "10.000" dibaca sebagai 10000 rupiah, supaya format spreadsheet yang lazim tetap diterima.
16. Sebagai pemilik, saya ingin nilai uang desimal atau teks yang bukan angka ditolak per baris dengan pesan jelas, supaya tidak ada harga yang dibulatkan diam-diam.
17. Sebagai pemilik, saya ingin melihat progress saat file dibaca, supaya aplikasi tampak bekerja dan tidak seolah macet pada file besar.
18. Sebagai pemilik, saya ingin pesan yang jelas bila file bukan `.xlsx`, rusak, terlalu besar, atau kolom wajibnya hilang, supaya saya tahu harus berbuat apa.
19. Sebagai pemilik, saya ingin setelah impor selesai melihat ringkasan "N produk ditambahkan, M baris dilewati", supaya hasilnya terverifikasi.
20. Sebagai pemilik, saya ingin impor tetap berfungsi tanpa internet, karena Henshin bekerja offline.
21. Sebagai pemilik, saya ingin file yang sama boleh diimpor dua kali tanpa merusak data, karena baris yang barcode-nya sudah ada akan dilewati dengan aman.
22. Sebagai kasir, saya tidak ingin menu impor ini mengganggu alur kasir harian, karena impor adalah pekerjaan pemilik yang jarang dilakukan.

## Keputusan implementasi

- Use case baru `ImportProducts` di lapisan domain, menerima hasil parse (daftar
  baris + daftar galat), dipanggil dari layar Daftar Produk setelah konfirmasi —
  tidak ada event baru di `ProductBloc`, mengikuti pola layar memanggil use case
  langsung (ADR-028).
- Parser berada di lapisan data: bytes `.xlsx` → daftar baris tervalidasi +
  daftar galat. Header tetap bahasa Indonesia dan tidak peka huruf besar/kecil;
  kolom tambahan diabaikan; kolom wajib hilang → seluruh impor batal dengan
  pesan.
- Kolom file: **wajib** `Nama`, `Harga Jual`; **opsional** `Harga Modal`, `Stok`,
  `Kategori`, `Barcode`, `Ambang Stok`.
- Uang selalu `int` rupiah: buang "Rp", spasi, dan titik pemisah ribuan; sisa yang
  bukan digit → galat baris (desimal tidak dibulatkan diam-diam).
- Nilai bawaan bila kolom kosong: Harga Modal 0, Stok 0, Ambang Stok 5, Kategori
  `Umum` (dicari-atau-dibuat seperti kategori lain), Barcode kosong → null,
  status selalu aktif, gambar tidak diimpor.
- Barcode: dipangkas, blank → null; duplikat di dalam file **atau** sudah ada di
  DB → baris dilewati + dilaporkan. Tidak pernah menimpa produk lama (konsisten
  ADR-009, ADR-045).
- Kategori lewat `findOrCreateCategory` (ADR-038): cocok tanpa peka kapitalisasi,
  dibuat bila belum ada, tidak bisa dihapus dari alur ini.
- Stok awal hanya lewat `addProduct` → satu baris `stock_movements` per produk
  (ADR-011), atomik bersama insert produknya.
- Semua baris valid diinsert dalam **satu transaksi DB**; baris galat dilewati
  tanpa membatalkan baris valid. Impor hanya INSERT — tidak pernah
  UPDATE/DELETE produk yang sudah ada.
- Gerbang PIN sebelum pilih file, konsisten §6 AGENTS.md (perubahan harga/harga
  modal terkunci PIN) — keputusan pemilik saat sesi spec.
- Alur file mengikuti pola `RestoreAction`: `FilePicker` + validasi ekstensi
  `.xlsx` sendiri (filter picker Android sering diabaikan), baca bytes langsung
  dari `PlatformFile` tanpa butuh path disk, progress dialog terblokir, lalu
  dialog hasil berisi ringkasan + daftar galat per nomor baris.
- Pembatas: file > 5 MB atau > 2.000 baris ditolak dengan pesan jelas. Parsing
  dijalankan di isolate terpisah supaya UI tidak tersendat.
- Dependensi baru: satu paket pembaca `.xlsx` murni Dart — status maintenance di
  pub.dev diperiksa dan dikunci sebelum ditambahkan (kebiasaan PRD soal library).
- Tidak ada generator file template: format kolom ditampilkan sebagai bantuan di
  dalam UI.
- Entri UI: aksi "Impor Excel" di layar Daftar Produk, sejajar dengan aksi tambah
  produk. Daftar produk tidak butuh refresh manual karena `watchAllProducts`
  reaktif — stream ikut memancarkan produk baru tanpa event bloc tambahan.
- Saat eksekusi, PRD §1.4 dan AGENTS §6 wajib diedit: "import CSV di luar scope"
  diganti menjadi "impor produk Excel diizinkan dengan aturan spec ini" — tanpa
  itu sesi agent berikutnya akan menolak fitur ini.

## Keputusan pengujian

- Test yang baik hanya memeriksa perilaku lewat interface publik, bukan detail
  implementasi; ekspektasi berasal dari sumber kebenaran independen (literal
  yang sudah diketahui / spesifikasi), bukan disalin dari cara kode bekerja.
- Seam perilaku tunggal: `ImportProducts` diuji terhadap `ProductRepositoryImpl`
  dengan Drift in-memory (ADR-012 — alur yang bolak-balik ke DB diuji di level
  repository).
- Unit murni tanpa DB: parser (bytes → hasil) — prior art
  `receipt_formatter_test.dart`.
- Kasus wajib: header salah/hilang → batal; `Rp 10.000` → 10000; barcode kembar
  dalam file dan vs DB → dilewati + dilaporkan; kategori baru dibuat,
  kapitalisasi tidak terpecah; stok awal menulis tepat satu baris
  `stock_movements`; kegagalan di tengah transaksi → rollback penuh; snapshot
  produk lama tidak berubah sama sekali setelah impor.
- Tidak ada test bloc (tidak ada perubahan bloc); widget test hanya untuk
  komponen UI murni tanpa DB (ADR-012).

## Di luar lingkup

- Impor CSV, impor gambar produk, impor transaksi/penyesuaian stok.
- Update atau merge produk yang sudah ada dari file.
- Ekspor Excel (tetap ditunda pemilik, FR-15).
- Script seed tetap ada (ADR-005) — tidak dihapus atau digantikan oleh fitur
  ini.
- Seluruh daftar out-of-scope PRD §1.4 lainnya tetap berlaku.

## Catatan lanjutan

- Fitur ini membalik keputusan PRD §1.4 (baris 117) dan PRD baris 264 (script
  seed tanpa fitur import) atas permintaan pemilik; edit dokumen itu bagian
  wajib dari langkah eksekusi.
- ADR baru kemungkinan perlu dicatat saat implementasi (kebijakan: barcode
  duplikat = lewati, bukan update; impor tanpa UPDATE/DELETE).
- Relasi ADR: 009 (barcode unique), 011 (ledger stok), 012 (seam pengujian), 028
  (pola panggil use case langsung), 038 (kategori find-or-create), 045 (produk
  terjual terkunci).
- Sudah dipecah jadi tujuh ticket di `issues/` (01–07) dan siap dikerjakan agent
  satu per satu. Urutan pengerjaan: ambil tiket terbuka yang semua `Blocked by`-nya
  sudah selesai, mulai dari nomor terkecil.
