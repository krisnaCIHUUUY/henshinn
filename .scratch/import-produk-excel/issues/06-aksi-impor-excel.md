# Aksi "Impor Excel" di layar Daftar Produk

Status: ready-for-agent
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
