# Barcode kembar dilewati, bukan ditimpa

Status: ready-for-agent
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
