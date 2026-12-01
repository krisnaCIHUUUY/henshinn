# Izinkan impor produk Excel di PRD dan AGENTS

Status: done
Type: task
Blocked by: tidak ada — bisa mulai langsung

Dikerjakan **paling awal** di antara semua tiket. Selama larangan lama masih
tertulis, sesi agent berikutnya akan menolak mengerjakan fitur ini — spec
menyebutkannya eksplisit di bagian "Catatan lanjutan".

## Yang dibangun

Tiga tempat masih menyatakan impor di dalam aplikasi sebagai terlarang:

- PRD §1.4 (baris 117), daftar out-of-scope.
- PRD sekitar baris 264, keputusan bahwa developer cukup menulis script seed
  sekali pakai "tanpa fitur import di aplikasi".
- `AGENTS.md` §6, daftar "No new features for: ... in-app CSV import ...".

Ubah ketiganya supaya impor produk dari file Excel **di dalam aplikasi**
diizinkan, dan rujuk spec `.scratch/import-produk-excel/spec.md` sebagai aturan
mainnya. Tidak ada perubahan kode di tiket ini.

Jangan melonggarkan lebih dari yang diminta: ekspor Excel (FR-15) tetap di luar
scope, dan seluruh butir out-of-scope lain di PRD §1.4 tetap berlaku.

## Kriteria penerimaan

- [ ] PRD §1.4 tidak lagi mencantumkan impor di dalam aplikasi sebagai
      out-of-scope; impor produk Excel disebut diizinkan dengan aturan spec.
- [ ] Catatan script seed di PRD diperbarui: seed tetap ada untuk data demo,
      tapi bukan lagi satu-satunya jalan memasukkan banyak produk.
- [ ] `AGENTS.md` §6 tidak lagi memuat larangan "in-app CSV import"; batas baru
      menyebut impor Excel diizinkan sesuai spec, dan tetap melarang impor
      transaksi/stok.
- [ ] FR-15 (ekspor Excel) tetap di luar scope — tidak ikut dilonggarkan.
- [ ] Tidak ada perubahan pada `lib/` maupun `test/`.

## Hasil implementasi

Selesai dan diverifikasi pemilik 2026-12-01.

- PRD §1.4: baris 117 tinggal "iOS dan web, serta cash drawer". Di bawah daftar
  ditambah blok **Pengecualian** yang mengizinkan impor produk Excel di dalam
  aplikasi dengan rujukan ke `spec.md`, sekaligus menegaskan ekspor Excel dan
  impor transaksi/stok tetap dilarang.
- PRD baris 264: seed tinggal untuk data demo; pemilik memasukkan produk aslinya
  lewat impor Excel.
- `AGENTS.md` §6: butir `in-app CSV import` dihapus, diganti butir izin yang
  menyebut impor transaksi/stok dan ekspor Excel tetap terlarang. Aturan PIN
  diperluas menjadi "void, restore, price/cost edits, and product import".
- Tidak ada perubahan `lib/` atau `test/`.
