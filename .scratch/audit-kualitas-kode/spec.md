# Perbaikan hasil audit kualitas kode Henshin

Status: ready-for-agent

Hasil sesi `/to-spec` dari laporan audit kualitas kode. Spec ini mengumpulkan
perbaikan yang harus dikerjakan nanti; bukan izin untuk mengubah perilaku produk
di luar yang tertulis di sini.

## Masalah

Audit menemukan beberapa celah yang bisa merusak data uang/stok atau membuat
pemilik kehilangan kepercayaan pada aplikasi:

- Layar pembayaran masih bisa mengirim dua penyimpanan transaksi untuk satu
  keranjang, dan tombol kembali saat transaksi sedang disimpan bisa membuat
  transaksi tersimpan tanpa struk yang terlihat.
- Nominal uang diterima bisa tersimpan di keranjang sementara kolom input di
  layar pembayaran terlihat kosong saat layar dibuka lagi.
- Kegagalan membaca status PIN dianggap "PIN belum dibuat", sehingga alur ganti
  PIN bisa terbuka tanpa verifikasi PIN lama dan pesan ke pemilik salah.
- Restore backup hanya memeriksa nama tabel dan versi skema, sementara salinan
  pengaman yang dibuat sebelum restore tidak bisa dipulihkan dari dalam
  aplikasi. Pemilik bisa kehilangan data setelah memulihkan file yang salah.
- Membatalkan share sheet backup masih menampilkan pesan "Backup dibuat".
- Ada jalur data stok yang bisa menjadi negatif bila daftar baris penjualan
  berisi produk yang sama lebih dari sekali.
- Kode, dependensi, label versi, dan artefak build yang tidak terpakai masih
  membebani repositori.

## Solusi

Perbaiki jalur transaksi, PIN, backup/restore, dan kebersihan repositori tanpa
menambah fitur baru atau dependensi baru. Perilaku yang diharapkan:

- Satu keranjang hanya bisa disimpan sekali; layar pembayaran tidak bisa
  ditinggalkan saat penyimpanan berjalan, dan nominal uang diterima selalu
  terlihat sama dengan yang dipakai transaksi.
- Kegagalan secure storage diperlakukan sebagai kegagalan, bukan "PIN belum
  ada"; mengganti PIN yang sudah ada selalu melewati verifikasi PIN lama.
- Restore menolak file yang rusak atau tidak cocok skemanya sebelum menyentuh
  database aktif; salinan pengaman sebelum restore bisa dipulihkan lewat satu
  aksi ber-PIN di Pengaturan.
- Share sheet yang dibatalkan dilaporkan sebagai batal, bukan berhasil.
- Penjualan dengan baris produk kembar digabung per produk sebelum cek stok,
  sehingga jumlah yang diminta selalu dibandingkan dengan stok sebenarnya.
- Kode mati, dependensi tak terpakai, nomor versi hardcoded, dan laporan build
  yang ikut ter-commit dibersihkan.

## User story

1. Sebagai kasir, saya ingin tombol "Selesaikan transaksi" tidak memicu penyimpanan ganda walau disentuh cepat dua kali, supaya stok dan penjualan tidak tercatat dua kali.
2. Sebagai kasir, saya ingin tombol "Selesaikan transaksi" mati dan berubah menjadi "Menyimpan..." selama transaksi disimpan, supaya saya tahu aplikasi sedang bekerja dan tidak menekannya lagi.
3. Sebagai kasir, saya ingin transaksi yang gagal disimpan tetap menampilkan pesan kesalahan dan mempertahankan keranjang, supaya saya bisa mencoba lagi tanpa memasukkan ulang semua produk.
4. Sebagai kasir, saya ingin tombol kembali dan gestur kembali tidak menutup layar pembayaran selama transaksi sedang disimpan, supaya saya tidak kehilangan struk transaksi yang ternyata berhasil.
5. Sebagai pemilik, saya ingin setiap transaksi yang berhasil disimpan langsung membawa saya ke struk, supaya saya yakin penjualan sudah tercatat.
6. Sebagai kasir, saya ingin pesan "Menyimpan..." tidak hilang hanya karena saya tidak sengaja menekan kembali, supaya alur pembayaran tetap selesai di layar yang benar.
7. Sebagai kasir, saya ingin nominal uang diterima yang sudah saya ketik tetap terlihat ketika saya kembali ke layar pembayaran, supaya saya tidak menyelesaikan transaksi dengan nominal tersembunyi.
8. Sebagai kasir, saya ingin pilihan uang cepat yang pernah dipilih tetap terlihat sebagai pilihan saat layar pembayaran dibuka kembali, supaya tampilan sesuai dengan nominal yang tersimpan.
9. Sebagai kasir, saya ingin kartu kembalian dan tombol selesai mengikuti nominal yang benar-benar terlihat di kolom uang diterima, supaya saya tidak salah memberi kembalian.
10. Sebagai kasir, saya ingin mengosongkan atau mengubah isi keranjang tetap memperbarui perhitungan pembayaran dengan benar, supaya nominal lama tidak tertinggal di transaksi baru.
11. Sebagai pengguna, saya ingin layar pengaturan menampilkan pesan yang jelas bila status PIN gagal dibaca, supaya saya tidak disuruh membuat PIN baru padahal PIN saya masih ada.
12. Sebagai pemilik, saya ingin semua aksi ber-PIN menolak dengan pesan kegagalan storage, bukan pesan "Buat PIN dulu", supaya saya tahu masalah sebenarnya.
13. Sebagai pemilik, saya ingin alur "Buat PIN" tidak terbuka ketika pembacaan status PIN gagal, supaya orang lain tidak bisa memanfaatkan gangguan storage untuk mengganti PIN.
14. Sebagai pemilik, saya ingin PIN yang sudah ada tidak bisa dibuat ulang tanpa verifikasi PIN lama, termasuk kalau layar atur PIN dibuka lewat jalur internal lain, supaya PIN tetap menjadi pelindung void, restore, dan ubah harga.
15. Sebagai pemilik, saya ingin alur "Ganti PIN" dari Pengaturan tetap meminta PIN lama lebih dulu, supaya mengganti PIN tetap aman dan tidak berubah dari kebiasaan saya.
16. Sebagai pemilik, saya ingin menutup alur ganti PIN setelah PIN lama salah tidak membuka form PIN baru, supaya percobaan yang gagal tidak bisa berlanjut.
17. Sebagai pemilik, saya ingin masa tunggu setelah beberapa kali PIN salah tetap berjalan seperti sekarang, supaya perbaikan ini tidak melonggarkan perlindungan PIN.
18. Sebagai pemilik, saya ingin file backup yang rusak atau terpotong ditolak sebelum mengganti database, supaya data yang sedang aktif tidak ikut rusak.
19. Sebagai pemilik, saya ingin file SQLite asing yang hanya kebetulan punya nama tabel sama ditolak, supaya restore tidak mengganti data dengan database yang tidak bisa dibuka aplikasi.
20. Sebagai pemilik, saya ingin backup dari versi aplikasi yang lebih lama tetap diterima dan bisa dimigrasikan, supaya backup lama tidak menjadi sia-sia.
21. Sebagai pemilik, saya ingin validasi restore tidak mengubah file backup asli milik saya, supaya file itu tetap utuh walau ditolak atau dibatalkan.
22. Sebagai pemilik, saya ingin pesan penolakan restore menyebut alasan yang bisa saya pahami, supaya saya tahu apakah file salah, rusak, atau dari versi yang lebih baru.
23. Sebagai pemilik, saya ingin salinan pengaman sebelum restore bisa dipulihkan dari Pengaturan, supaya saya bisa membatalkan restore yang salah tanpa komputer atau ADB.
24. Sebagai pemilik, saya ingin aksi membatalkan restore terakhir meminta PIN dan konfirmasi, supaya tidak ada yang tidak sengaja mengembalikan data lama.
25. Sebagai pemilik, saya ingin aksi "Batalkan restore terakhir" hanya muncul kalau salinan pengamannya masih ada, supaya saya tidak melihat tombol yang pasti gagal.
26. Sebagai pemilik, saya ingin salinan pengaman tidak menimpa dirinya sendiri saat dipulihkan, supaya data sebelum restore benar-benar bisa kembali.
27. Sebagai pemilik, saya ingin setelah membatalkan restore terakhir aplikasi meminta tutup dan buka lagi seperti restore biasa, supaya koneksi database tidak setengah mati.
28. Sebagai pemilik, saya ingin salinan pengaman yang sudah dipakai tidak meninggalkan tombol batal yang membingungkan, supaya satu restore yang salah hanya punya satu langkah pembatalan yang jelas.
29. Sebagai pemilik, saya ingin aplikasi tetap jujur bahwa salinan pengaman ada di cache dan bisa dibuang Android, supaya saya tidak menganggapnya sebagai backup permanen.
30. Sebagai pemilik, saya ingin membatalkan share sheet backup tidak menampilkan pesan "Backup dibuat", supaya saya tahu backup itu tidak tersimpan.
31. Sebagai pemilik, saya ingin status `unavailable` dari share sheet Android tetap dianggap berhasil seperti keputusan sebelumnya, supaya pengingat backup tidak muncul terus-menerus di HP Android.
32. Sebagai pemilik, saya ingin waktu backup terakhir tidak berubah ketika share sheet saya batalkan, supaya pengingat backup tetap mengingatkan saya.
33. Sebagai pemilik, saya ingin backup yang benar-benar dibagikan tetap menampilkan pesan berhasil, supaya saya mendapat konfirmasi setelah memilih tujuan backup.
34. Sebagai pengguna aplikasi, saya ingin transaksi dengan baris produk yang sama digabung sebelum pengecekan stok, supaya dua baris yang masing-masing muat tetapi totalnya melebihi stok tetap ditolak.
35. Sebagai pemilik, saya ingin penjualan yang ditolak karena stok kurang tidak meninggalkan transaksi, item, perubahan stok, atau baris ledger, supaya aturan atomik tetap terjaga.
36. Sebagai pemilik, saya ingin satu produk dalam satu transaksi tetap menghasilkan satu baris item dan satu baris ledger keluar, supaya riwayat stok mudah dibaca dan dijumlahkan.
37. Sebagai pengembang, saya ingin use case, metode DAO, dan metode repository yang tidak punya pemanggil dihapus, supaya tidak ada jalur mati yang membingungkan saat membaca kode.
38. Sebagai pengembang, saya ingin dependensi yang tidak pernah diimpor dihapus dari daftar dependensi, supaya build dan lockfile lebih ringan.
39. Sebagai pengembang, saya ingin semua test, analyze, dan resolusi dependensi tetap hijau setelah pembersihan, supaya penghapusan tidak memutus pemanggil tersembunyi.
40. Sebagai pemilik, saya ingin layar Tentang Henshin tidak menampilkan nomor versi yang bisa basi, supaya tidak ada informasi salah setelah versi aplikasi dinaikkan.
41. Sebagai pengembang, saya ingin laporan build Gradle tidak ikut dilacak git, supaya build lokal tidak membuat working tree kotor.
42. Sebagai pengembang, saya ingin folder build Android diabaikan oleh git, supaya artefak build berikutnya tidak masuk lagi tanpa sengaja.
43. Sebagai pengembang, saya ingin keputusan yang berubah dari ADR lama dicatat dan utang teknis yang selesai dihapus dari daftar, supaya dokumentasi tidak bertentangan dengan kode.
44. Sebagai pemilik, saya ingin tidak ada fitur baru atau perubahan aturan uang/stok/PIN di luar perbaikan ini, supaya ruang lingkup tetap kecil dan aman.

## Keputusan implementasi

- **Keranjang dan pembayaran**
  - `CartBloc` menolak event `CartCheckedOut` kedua selama status masih `saving`; penjagaan lama untuk keranjang kosong tetap ada. Tidak perlu mengubah model state atau menambah lapisan baru.
  - `PaymentScreen` memblokir tombol dan gestur kembali selama status `saving`. Setelah sukses, alur tetap mengganti layar dengan struk; setelah gagal, tetap di layar pembayaran dengan keranjang utuh dan pesan kesalahan.
  - `PaymentScreen` mengisi kolom uang diterima dari `paymentAmount` yang tersimpan di `CartBloc` saat layar dibuat, sehingga input yang terlihat, pilihan uang cepat, kembalian, dan tombol selesai selalu memakai angka yang sama. Tidak ada reset diam-diam saat pengguna kembali ke kasir.
  - Tidak ada perubahan pada `CartState.canCheckout`, format uang, atau aturan pembayaran tunai.

- **Stok dan penjualan**
  - `TransactionDao.createSale` menggabungkan baris dengan `productId` yang sama sebelum validasi stok. Total kuantitas per produk dibandingkan dengan stok produk di dalam transaksi yang sama; bila kurang, seluruh transaksi dibatalkan seperti ADR-016.
  - Produk yang sudah digabung ditulis sebagai satu baris `transaction_items` dan satu baris `stock_movements` keluar, sehingga ADR-011, ADR-014, dan ADR-015 tetap berlaku.
  - Validasi repository yang sudah ada untuk keranjang kosong dan kuantitas tidak positif tetap dipertahankan. DAO boleh menolak kuantitas tidak positif sebagai pertahanan tambahan.

- **PIN**
  - Semua pemakai `hasPin` membedakan tiga keadaan: PIN ada, PIN belum ada, dan pembacaan gagal. Hasil gagal tidak boleh dipetakan menjadi `false`.
  - `PinGate` menampilkan pesan kegagalan storage dan menolak aksi; `SettingScreen` menyimpan keadaan gagal dan tidak membuka alur atur PIN saat status gagal.
  - Layar atur PIN tidak boleh menjadi pintu belakang: bila PIN sudah ada, layar itu menolak membuat/mengganti PIN kecuali dibuka dari alur Pengaturan yang sudah lolos verifikasi PIN lama. Rute atur PIN yang dibuka tanpa bukti verifikasi harus ditolak dengan pesan yang jelas.
  - Perilaku verifikasi PIN, hash PBKDF2, jumlah percobaan, dan masa tunggu tidak berubah. `setPin` tetap menjadi operasi primitif di repository setelah lapisan alur yang berwenang menyetujuinya.

- **Validasi backup dan restore**
  - `BackupRepositoryImpl.validate` tetap membuka kandidat dengan `sqlite3` mode read-only dan tidak pernah membukanya sebagai `AppDatabase`, sesuai ADR-041.
  - Validasi ditambah pemeriksaan integritas SQLite dan pemeriksaan kolom yang wajib untuk `user_version` file tersebut. Backup dengan skema lebih tua yang sah tetap diterima; daftar kolom wajib mengikuti versi skema yang didukung, bukan hanya skema terbaru.
  - Semua validasi dijalankan sebelum salinan pengaman dibuat dan sebelum database aktif disentuh. Pesan kegagalan tetap spesifik dan bisa ditampilkan ke pemilik.
  - Tidak ada perubahan skema database dan tidak ada kenaikan `schemaVersion`.

- **Salinan pengaman restore**
  - Tetap satu file salinan pengaman, selalu ditimpa, di cache aplikasi; tidak ada riwayat atau pemilih file backup di dalam aplikasi.
  - `BackupRepository` mendapat kontrak untuk mengecek keberadaan salinan pengaman dan memulihkannya. Pemulihan salinan pengaman memakai file sementara/staging lebih dulu supaya file sumber tidak tertimpa oleh `VACUUM INTO` salinan pengaman baru.
  - Aksi "Batalkan restore terakhir" ditambahkan di kartu Backup pada Pengaturan, hanya terlihat bila salinan pengaman ada, wajib PIN, memakai konfirmasi, progress yang memblokir, dan dialog wajib tutup-buka aplikasi sesuai ADR-039.
  - Setelah pembatalan restore berhasil, salinan pengaman dihapus supaya tombol batal tidak menawarkan langkah yang membingungkan. Bila salinan pengaman tidak ada karena dibuang Android, tombol tidak ditampilkan dan batas cache tetap dijelaskan di ADR.
  - Ini membuka kembali sebagian ADR-040 dan ADR-041: salinan pengaman sekarang punya satu jalur pemulihan ber-PIN, dan validasi tidak lagi hanya mengandalkan nama tabel. Kedua ADR harus diperbarui agar sesuai dengan perilaku baru; batas "cache boleh dibuang OS" tetap diterima.

- **Hasil share sheet backup**
  - Hasil `exportAndShare` harus membedakan backup yang dianggap berhasil (termasuk `ShareResultStatus.unavailable` sesuai ADR-035) dari share sheet yang dibatalkan.
  - `BackupAction` dan `SettingScreen` hanya menampilkan "Backup dibuat" dan menyegarkan tampilan untuk hasil berhasil. Untuk `dismissed`, tampilkan pesan batal yang jelas dan jangan ubah `lastBackupAt`.
  - Perilaku `unavailable` tetap dianggap berhasil dan tetap mencatat `lastBackupAt`; jangan mengubah keputusan ADR-035.

- **Kebersihan kode dan repositori**
  - Hapus empat use case produk yang tidak dipanggil, metode repository `getProductById` yang hanya dipakai use case mati, dua metode stok DAO produk yang tidak dipakai, dan dua query transaksi lama yang tidak dipakai. Metode DAO `getProductById` yang dipakai internal tetap dipertahankan.
  - Hapus dependensi runtime yang tidak pernah diimpor (`cupertino_icons`, `flutter_draft`, `google_fonts`, `vibration`, `fl_chart`) dan dependensi dev `json_serializable`; jangan menambah dependensi baru. Jalankan `flutter pub get` dan pastikan lockfile ikut benar.
  - Hapus teks nomor versi hardcoded dari baris "Tentang Henshin"; cukup sisakan keterangan singkat yang tidak menyebut nomor versi. Tidak perlu menambah paket pembaca versi aplikasi.
  - Hapus laporan build Gradle dari indeks git dan abaikan folder build Android di gitignore agar build lokal tidak mengotori working tree.
  - Tidak ada refactor arsitektur atau pemindahan pemanggilan repository di luar penghapusan kode mati.

- **Dokumentasi penutupan**
  - Perbarui ADR yang berubah (minimal ADR-035 bila perlu, ADR-040, dan ADR-041), lalu perbarui `docs/progress.md` termasuk tabel utang teknis yang sudah selesai. Jangan membuat folder ADR baru dan jangan menomori ulang ADR lama.

## Keputusan pengujian

- Test yang baik menguji perilaku yang terlihat oleh pemakai atau kontrak modul, bukan detail implementasi seperti jumlah pemanggilan internal tanpa alasan. Test harus bisa gagal karena bug nyata dan tidak bergantung pada urutan frame yang rapuh.
- Seam yang dipakai adalah seam yang sudah ada di proyek; tidak perlu seam produksi baru selain memperluas kontrak repository backup yang sudah ada:
  - **Seam bloc:** `CartBloc` diuji dengan use case `CreateSale` palsu, mengikuti pola test bloc yang sudah ada. Test memastikan dua event checkout yang berdekatan saat penyimpanan pertama belum selesai hanya menghasilkan satu penyimpanan, dan kegagalan tetap bisa di-retry.
  - **Seam repository/DAO dengan Drift nyata:** test penjualan dan stok memakai database Drift in-memory/temp dengan `test()` async nyata, mengikuti pola test penjualan dan pergerakan stok yang sudah ada. Kasus wajib: stok 5 dengan dua baris kuantitas 3 ditolak tanpa meninggalkan header, item, perubahan stok, atau ledger; baris kembar yang sah digabung menjadi satu item dan satu ledger keluar.
  - **Seam repository backup dengan file temp:** test validasi dan restore memakai database temp, direktori temp, dan callback share palsu, mengikuti pola test backup/restore yang sudah ada. Kasus wajib: file rusak/terpotong ditolak, file dengan tabel benar tetapi kolom salah ditolak, backup skema lama yang sah diterima, validasi tidak menulis ke file kandidat, `dismissed` dibedakan dari `unavailable`, dan pemulihan salinan pengaman mengembalikan data lama tanpa menimpa sumber sebelum dibaca.
  - **Seam repository PIN dengan fake secure storage:** memakai fake platform interface yang sudah ada untuk menguji `hasPin` yang melempar error, `PinGate` menolak dengan pesan storage, dan alur ganti PIN yang sudah ada tetap meminta PIN lama. Jangan memakai database untuk test PIN.
  - **Seam widget murni:** `PaymentScreen` dan alur Pengaturan/PIN diuji dengan widget test tanpa stream Drift sesuai ADR-012. Kasus wajib: tombol selesai mati dan "Menyimpan..." tampil saat saving, back tidak menutup layar saat saving, membuka ulang layar pembayaran menampilkan nominal dan pilihan uang cepat yang sama, pesan "Backup dibuat" tidak muncul saat share dibatalkan, dan aksi "Batalkan restore terakhir" hanya tampil saat salinan pengaman ada.
- Test yang ada untuk penjualan, stok, restore, PIN, dan DI harus tetap hijau tanpa pelemahan. Test baru ditambahkan di dekat test sejenis yang sudah ada, bukan di file test baru yang terpisah jauh dari polanya.
- Setelah perubahan dijalankan `flutter analyze` dan `flutter test`; test DI tetap menjadi penjaga utama agar penghapusan kode/dependensi tidak memutus wiring runtime.

## Di luar scope

- Perbaikan atas pengamatan kecil yang sengaja tidak dimasukkan ke laporan audit: kegagalan rename setelah database ditutup, pembulatan teks masa tunggu PIN, wildcard pencarian, baris settings yang hilang, dan jendela tekan ganda pada tombol backup/restore.
- Fitur baru yang dilarang PRD seperti sinkronisasi cloud, multi-perangkat, multi-outlet, pengguna ganda, QRIS/transfer/kartu, loyalti, ekspor Excel, atau integrasi lain.
- Perubahan aturan uang, pajak/diskon, void, laporan laba, atau skema database.
- Perubahan algoritma hash PIN, panjang PIN, atau kebijakan masa tunggu.
- Menambah dependensi baru; spec ini hanya menghapus dependensi yang tidak terpakai.
- Perubahan desain UI besar atau pemindahan lokasi penyimpanan backup ke folder publik/SAF.
- Menjalankan commit atau membuat tiket implementasi sebelum pemilik meminta.

## Catatan lanjutan

- **Konflik ADR yang disengaja:** spec ini membuka kembali ADR-040 (salinan pengaman sebelumnya tanpa UI) dan ADR-041 (validasi hanya nama tabel karena mengandalkan salinan pengaman ADR-040). Alasannya: kedua keputusan itu saling bergantung, dan bila salinan pengaman tidak bisa dipulihkan oleh pemilik, risiko file restore yang lolos validasi menjadi kehilangan data yang nyata. Batas lain dari ADR-040 (satu file, cache boleh dibuang OS, bukan backup permanen) tetap dipertahankan.
- **ADR-035 tetap dihormati:** `unavailable` tetap dihitung berhasil; perubahan hanya pada pelaporan `dismissed` agar UI tidak berbohong.
- **ADR-011, ADR-014, ADR-015, ADR-016 tetap berlaku:** agregasi baris penjualan dilakukan di dalam transaksi yang sama dan tetap menulis satu baris ledger per produk.
- **ADR-039 tetap berlaku:** setelah restore atau pembatalan restore berhasil, aplikasi tetap meminta tutup dan buka lagi dan tidak mencoba membangun ulang DI di proses yang sama.
- Seam pengujian di atas adalah usulan yang mengikuti pola test proyek saat ini; bila pemilik menginginkan seam lain, sesuaikan sebelum implementasi dimulai.
