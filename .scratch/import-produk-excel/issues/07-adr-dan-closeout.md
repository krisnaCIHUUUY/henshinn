# Catat ADR, perbarui progres, verifikasi manual

Status: done
Type: task
Blocked by: 06

## Yang dibangun

Penutupan langkah sesuai `AGENTS.md` §5.

- **ADR baru** di `docs/keputusan-arsitektur.md` untuk keputusan yang tidak bisa
  ditebak dari kode:
  - barcode duplikat diperlakukan sebagai *lewati*, bukan *update*;
  - impor hanya INSERT — tidak pernah UPDATE atau DELETE produk yang ada;
  - pilihan paket pembaca `.xlsx` beserta alasannya;
  - stok awal 0 tidak menulis baris `stock_movements` — klarifikasi ADR-011,
    berlaku untuk impor maupun pembuatan produk manual.
  Ambil nomor urut berikutnya yang masih kosong; jangan menomori ulang ADR lama.
- **`docs/progress.md`** diperbarui di semua bagian yang basi, bukan hanya
  bagian baru: tanggal "Diperbarui", baris tabel ringkasan, kalimat
  "berikutnya", jumlah test (hitung dari `flutter test`, jangan menebak),
  paragraf verifikasi manual, dan tabel tech-debt.
- **Verifikasi manual** dicatat: impor file nyata, impor file dengan sebagian
  baris rusak, dan impor ulang file yang sama.

## Kriteria penerimaan

- [ ] ADR bernomor urut berikutnya, dengan keputusan, alasan, dan batas yang
      diterima — bukan sekadar ringkasan kode.
- [ ] `docs/progress.md` konsisten di seluruh bagian, jumlah test cocok dengan
      hasil `flutter test` sebenarnya.
- [ ] Paragraf verifikasi manual menyebut perangkat dan file yang dipakai.
- [ ] `flutter analyze` dan `flutter test` hijau.
- [ ] Tidak ada commit yang dijalankan tanpa permintaan pemilik.

## Hasil implementasi

Selesai 2026-12-08. Commit **tidak** dijalankan; teks commit diserahkan ke
pemilik.

- **ADR-067** baru: barcode kembar dilewati, bukan ditimpa; dua alasan
  dibedakan; pemeriksaan di dalam transaksi. Tiga topik lain di daftar ADR sudah
  dikunci sebelum tiket ini dan tidak diduplikasi: pilihan pembaca `.xlsx` ada
  di ADR-062, aturan INSERT-only ada di ADR-061 + ADR-065, dan stok awal 0 ada di
  ADR-066. ADR-061 dan ADR-065 diperbarui supaya tidak lagi menyebut tiket 05
  sebagai pekerjaan tersisa.
- **`docs/progress.md`**: header (2026-12-08, tujuh dari tujuh tiket), kalimat
  "berikutnya", jumlah tes **239** (dihitung dari `flutter test`, bukan
  perkiraan), paragraf verifikasi manual, bagian baru "Impor produk Excel —
  tiket 05–07", dan tabel utang teknis. Dua baris usang dihapus (barcode kembar
  menggagalkan seluruh impor; `ImportSummary.skipped` belum pernah berisi),
  empat baris diperbarui, tiga baris baru ditambahkan.
- **Verifikasi manual yang tercatat**: tiket 05–06 dibaca dan disetujui pemilik
  lewat kode + keluaran suite di mesin pengembang. Demo di HP dengan berkas
  `.xlsx` nyata **belum** dilakukan, jadi kriteria itu tetap terbuka dan
  dicatat sebagai utang teknis — bukan diklaim selesai.
- `flutter analyze` bersih; `flutter test` **239 tes** hijau. Tiket 05, 06, dan
  07 ditandai `Status: done`; klaim pendaftaran `ProductXlsxParser` di tiket 04
  dikoreksi.

