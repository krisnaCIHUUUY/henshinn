# Catat ADR, perbarui progres, verifikasi manual

Status: ready-for-agent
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
