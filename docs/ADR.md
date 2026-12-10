# Architectural Decision Records (ADR) — PiaraKu

<<<<<<< HEAD
## ADR-001: Pemisahan Business Rules ke dalam Domain Use Cases
author:Reno
- **Status:** Accepted
- **Konteks:** Modul A (Pets & Core Clock) memiliki aturan bisnis kompleks yang melibatkan banyak parameter sekaligus, seperti penurunan statistik per jam, twist *double hunger* saat malam hari (`TW-01`), kondisi sakit/kabur, serta syarat *happiness* sebelum memberi makan (`TW-03`). Menaruh seluruh logika ini di dalam `PetViewModel` akan membuat *ViewModel* terlalu gemuk dan sulit diuji.
- **Keputusan:** Seluruh aturan inti diekstraksi ke dalam kelas *Use Case* terpisah di layer `domain/` (`AdvanceTimeUseCase`, `FeedPetUseCase`, dan `AdoptPetUseCase`), sedangkan `PetViewModel` hanya bertugas mengelola *UI state*, status *loading* (`_runBusy`), dan meneruskan aksi pengguna.
- **Konsekuensi:**
  - Logika bisnis menjadi murni dan dapat diuji secara terisolasi melalui *unit test* tanpa ketergantungan pada widget Flutter.
  - Setiap perubahan aturan permainan (seperti keseimbangan statistik) cukup dilakukan di satu kelas *Use Case*.

---

## ADR-002: Imutabilitas Model Domain (`Pet`) dengan Pola `copyWith`
- **Status:** Accepted
- **Konteks:** Objek `Pet` dibaca dan dimodifikasi di berbagai alur (pemberian makan, bermain, pergantian jam, hingga pengecekan pencapaian lintas modul). Mutasi langsung pada properti objek berisiko menimbulkan *side effect* dan membuat perubahan *state* sulit dilacak oleh UI (NFR-ARS-11).
- **Keputusan:** Kelas `Pet` dirancang sebagai *immutable object* dengan seluruh field bertipe `final` serta menyediakan metode `copyWith()` untuk menghasilkan salinan baru setiap kali terjadi perubahan status, lengkap dengan serialisasi JSON (`toJson` / `fromJson`).
- **Konsekuensi:**
  - Mencegah perubahan data tidak sengaja (*accidental mutation*) antar-layer.
  - Memudahkan perbandingan *state* sebelum dan sesudah aksi (misalnya mendeteksi apakah peliharaan baru saja sembuh dari sakit atau naik tahap pertumbuhan).

---

## ADR-003: Komunikasi Lintas Modul Melalui Kontrak Abstract Repository
- **Status:** Accepted
- **Konteks:** Modul A perlu berinteraksi dengan Modul B (Shop/Inventory & Wallet) serta Modul C (Expeditions & Achievements) saat memberi makan peliharaan, memajukan jam, atau mengadopsi peliharaan baru, namun setiap modul dikerjakan secara paralel oleh anggota tim berbeda.
- **Keputusan:** Modul A tidak bergantung pada kelas implementasi konkret milik modul lain, melainkan hanya berkomunikasi melalui kontrak `abstract class` (`InventoryRepository`, `WalletRepository`, `ExpeditionRepository`, dan `AchievementTracker`) sesuai NFR-ARS-06.
- **Konsekuensi:**
  - Pengembangan Modul A dapat diselesaikan secara independen tanpa menunggu implementasi penyimpanan modul lain rampung.
  - Memungkinkan pembuatan *Fake Repository* ringan saat menulis *unit test* untuk Modul A.

---

## ADR-004: Abstraksi Penyimpanan Lokal Menggunakan `StorageService`
- **Status:** Accepted
- **Konteks:** Seluruh modul membutuhkan penyimpanan lokal persisten berbasis `SharedPreferences` (NFR-DAT-01), namun pemanggilan `SharedPreferences.getInstance()` secara langsung di setiap repository akan menduplikasi kode *boilerplate*.
- **Keputusan:** Menyediakan pembungkus terpusat `StorageService` pada `lib/core/services/storage_service.dart` yang diinjeksikan ke masing-masing *repository* (`PetRepositoryImpl`, `GameClockRepositoryImpl`, dll.).
- **Konsekuensi:**
  - Konsistensi akses baca/tulis data lokal di seluruh modul.
  - Mempermudah pengujian *repository* dengan menyuntikkan *mock/fake* `StorageService`.
# Architectural Decision Records (ADR)

## ADR-001: Pemisahan Business Rules ke dalam Domain Use Cases
- **Status:** Accepted
- **Konteks:** Modul A (Pets & Core Clock) memiliki aturan bisnis kompleks yang melibatkan banyak parameter sekaligus, seperti penurunan statistik per jam, twist *double hunger* saat malam hari (`TW-01`), kondisi sakit/kabur, serta syarat *happiness* sebelum memberi makan (`TW-03`). Menaruh seluruh logika ini di dalam `PetViewModel` akan membuat *ViewModel* terlalu gemuk dan sulit diuji.
- **Keputusan:** Seluruh aturan inti diekstraksi ke dalam kelas *Use Case* terpisah di layer `domain/` (`AdvanceTimeUseCase`, `FeedPetUseCase`, dan `AdoptPetUseCase`), sedangkan `PetViewModel` hanya bertugas mengelola *UI state*, status *loading* (`_runBusy`), dan meneruskan aksi pengguna.
- **Konsekuensi:**
  - Logika bisnis menjadi murni dan dapat diuji secara terisolasi melalui *unit test* tanpa ketergantungan pada widget Flutter.
  - Setiap perubahan aturan permainan (seperti keseimbangan statistik) cukup dilakukan di satu kelas *Use Case*.
=======
## ADR-1: Kontrak Antar-Modul Menggunakan Abstract Class Repository
Author: Reno

**Context:**
Aplikasi PiaraKu dibagi menjadi tiga modul yang saling bergantung (Section 2.4): `FeedPetUseCase` di Modul A membutuhkan data item dari Modul B; `ClaimRewardUseCase` di Modul C menambahkan koin dan item ke Modul B; serta `AchievementTracker` di Modul C bereaksi terhadap peristiwa dari Modul A dan B. Sesuai NFR-ARS-05 dan NFR-ARS-06, repository tidak boleh saling mengenal secara langsung dan setiap modul hanya boleh bergantung pada *abstract class* repository milik modul lain.

**Decision:**
Seluruh akses data lintas-modul didefinisikan melalui kontrak *abstract class* di lapisan data (`PetRepository`, `GameClockRepository`, `ShopRepository`, `InventoryRepository`, `WalletRepository`, `ExpeditionRepository`, dan `AchievementRepository`) dengan masing-masing satu implementasi konkret (`*RepositoryImpl`) yang dirakit di `dependencies.dart` (NFR-ARS-04). Logika bisnis yang menggabungkan lebih dari satu repository ditempatkan di dalam kelas *Use-Case*.

**Rationale:**
Mengacu pada *Flutter Guide to App Architecture* (lapisan data dan *Dependency Inversion Principle*) serta NFR-ARS-06, memisahkan antarmuka (*abstract class*) dari implementasinya mencegah ketergantungan sirkular antar-anggota tim selama pengembangan paralel dan memungkinkan setiap modul diuji secara terisolasi menggunakan *fake repository* (NFR-TST-01).

**Rejected alternative:**
Mengizinkan `ViewModel` atau `Repository` dari satu modul memanggil langsung kelas implementasi konkret milik modul lain, atau menggabungkan seluruh operasi ke dalam satu *God Repository*. Opsi ini ditolak karena melanggar NFR-ARS-05 dan NFR-ARS-06 serta menyulitkan pembuatan *unit test* tanpa ketergantungan antar-modul.

**Consequences:**
- **Keuntungan:** Reno, Bryan, dan Jason dapat mengerjakan serta menguji modul masing-masing secara paralel sejak hari pertama setelah kontrak disepakati.
- **Konsekuensi/Biaya:** Setiap perubahan tanda tangan metode (*method signature*) pada *abstract class* repository harus disepakati bersama agar tidak mematahkan kompilasi di modul lain.
>>>>>>> origin/Jason

---

## ADR-2: Pemusatan Urutan Simulasi Waktu Per Jam pada AdvanceTimeUseCase
Author: Reno

**Context:**
Berdasarkan FR-WKT-01, FR-WKT-02, dan FR-WKT-03, waktu dalam aplikasi disimulasikan dan hanya maju melalui aksi *Skip 1 hour* (+1 jam) dan *Sleep* (+3 jam). Setiap kenaikan 1 jam wajib menjalankan 6 langkah secara berurutan: (1) pembaruan statistik seluruh peliharaan, (2) pembaruan penghitung jam sakit (`FR-PET-09`), (3) pemrosesan peliharaan yang kabur, (4) uang saku kelipatan 24 jam (`FR-WKT-04`), (5) penyelesaian ekspedisi yang tiba di `endHour` (`FR-EKS-04`), dan (6) evaluasi *achievement* (`FR-PCP-02`).

**Decision:**
Seluruh orkestrasi kenaikan waktu dienkapsulasi di dalam `AdvanceTimeUseCase` (Modul A) yang menerima `GameClockRepository`, `PetRepository`, `WalletRepository`, `ExpeditionRepository`, dan `AchievementTracker` melalui konstruktor (NFR-ARS-03). Untuk aksi *Sleep* (`FR-PET-04`), `AdvanceTimeUseCase` mengeksekusi siklus 1 jam sebanyak 3 kali secara berurutan.

**Rationale:**
Mengacu pada *Flutter Design Patterns and Best Practices* (lapisan *Domain / Use-Case* sebagai koordinator aturan bisnis lintas-entitas) dan NFR-ARS-05, menempatkan urutan eksekusi 6 langkah di satu *Use-Case* tunggal menjamin determinisme dan mencegah inkonsistensi urutan pada kasus batas seperti TC-07, TC-08, dan TC-17.

**Rejected alternative:**
Menempatkan pembaruan statistik, ekspedisi, dan uang saku di dalam `GameClockRepositoryImpl` atau langsung di `PetViewModel`. Opsi di repository melanggar NFR-ARS-05 (repository saling mengenal), sedangkan opsi di `ViewModel` melanggar NFR-ARS-01 karena logika domain masuk ke lapisan presentasi.

**Consequences:**
- **Keuntungan:** Urutan 6 langkah pada `FR-WKT-02` selalu identik baik dipicu oleh *Skip 1 hour* maupun *Sleep*, dan status/tahap pertumbuhan peliharaan tetap dapat dihitung secara murni dari data (*derived*, NFR-ARS-08).
- **Konsekuensi/Biaya:** `AdvanceTimeUseCase` memiliki ketergantungan pada beberapa *abstract repository* dari Modul B dan C sehingga membutuhkan penyediaan *fake repository* lengkap pada saat pengujian unit.

---

## ADR-3: Strategi Penyimpanan dan Rekonsiliasi Saldo Koin (FR-TKO-06)
Author: Bryan Thungadhi Jaya

**Context:**
Berdasarkan FR-TKO-05, FR-TKO-06, dan FR-TKO-07, setiap perubahan koin dari seluruh modul (Modul A, B, dan C) dicatat sebagai transaksi (`hour`, `amount`, `description`), dan saldo koin wajib selalu bernilai `100 + jumlah seluruh transaksi` serta tidak pernah negatif. Selain itu, UI-02/03/04 mewajibkan nilai koin pada *app bar* selalu identik di semua layar secara otomatis (NFR-ARS-07) dan tersimpan saat aplikasi ditutup (NFR-DAT-01).

**Decision:**
Saldo koin disimpan secara eksplisit sebagai *cached state* (`int _balance`) di dalam `WalletRepositoryImpl` (mengimplementasikan `WalletRepository`) yang diperbarui secara atomik bersamaan dengan penambahan daftar `Transaction`, serta direkonsiliasi ulang terhadap rumus `100 + sum(transactions)` saat aplikasi dipulihkan dari `StorageService`.

**Rationale:**
Mengacu pada *Flutter Guide to App Architecture* (menjadikan repository sebagai *single source of truth* yang mengekspos perubahan melalui `ChangeNotifier`/`Stream`), menyimpan saldo terhitung sekaligus menjaga sinkronisasinya dalam satu pintu (`WalletRepositoryImpl`) membuat pembacaan saldo oleh seluruh layar dan validasi `"Koin tidak cukup"` (`FR-TKO-07`) berjalan dalam kompleksitas $O(1)$ tanpa menghitung ulang seluruh histori transaksi setiap kali UI melakukan *rebuild*.

**Rejected alternative:**
Menghitung saldo secara dinamis dari nol (`100 + transactions.fold(...)`) pada setiap pemanggilan *getter* `balance` tanpa menyimpan variabel saldo. Opsi ini ditolak karena memicu komputasi berulang setiap kali *app bar* di berbagai layar dirender ulang.

**Consequences:**
- **Keuntungan:** Akses saldo koin di seluruh layar berlangsung cepat ($O(1)$), validasi penolakan saldo negatif (`FR-TKO-07`) langsung dan konsisten, serta mudah diverifikasi saat sesi permainan dimuat ulang.
- **Konsekuensi/Biaya:** `WalletRepositoryImpl` harus menjamin tidak ada metode yang mengubah `_balance` tanpa mencatat `Transaction` dalam operasi yang sama, serta wajib memvalidasi `100 + sum(transactions)` pada proses deserialisasi `StorageService`.

---

## ADR-4: Validasi Lokal dan Pencegahan Double-Submit pada Pembelian Toko
Author: Bryan Thungadhi Jaya

**Context:**
Berdasarkan FR-TKO-03, FR-TKO-08, dan NFR-UX-01, pembelian item menghubungi `ShopService.purchase()` yang memiliki latensi 1 detik dan potensi gagal 10% (SVC-01). Namun, penolakan validasi awal (`"Bola maksimal 1"`, `"Koin tidak cukup"`, `"Tas penuh"`) wajib langsung muncul tanpa menghubungi server, dan permintaan pembelian yang sedang berjalan tidak boleh terkirim dua kali meski tombol *Buy* ditekan berulang kali (TC-12, TC-13, TC-26).

**Decision:**
Validasi berurutan (1–3) ditempatkan sepenuhnya di dalam `BuyItemUseCase` sebelum memanggil `ShopRepository.purchaseItem()`, sementara status proses asinkron (`isPurchasing`) dikelola di dalam `ShopViewModel` untuk menjaga idempotensi dan menonaktifkan tombol *Buy* pada `ShopScreen` selama request berjalan.

**Rationale:**
Mengacu pada prinsip *Separation of Concerns* dalam *Flutter Design Patterns and Best Practices* dan NFR-ARS-01/05, koordinasi validasi yang melibatkan `WalletRepository`, `InventoryRepository`, dan `ShopRepository` berada di lapisan *Use-Case*, sedangkan status loading UI dan penguncian tombol berada di `ViewModel` agar logika domain tetap murni dan mudah diuji.

**Rejected alternative:**
Menaruh validasi stok dan saldo di dalam `ShopViewModel` atau `ShopRepositoryImpl`. Penempatan di `ViewModel` melanggar NFR-ARS-01 karena membocorkan aturan bisnis lintas-modul ke lapisan UI, sedangkan penempatan di `ShopRepositoryImpl` melanggar NFR-ARS-05 karena membuat repository saling bergantung.

**Consequences:**
- **Keuntungan:** Penolakan lokal (TC-12, TC-14) terjadi seketika tanpa *loading*; `BuyItemUseCase` dapat diuji secara terpisah dengan *fake repository* (NFR-TST-01); dan *double-tap* (TC-26) dicegah baik di level `ShopViewModel` maupun `ShopScreen`.
- **Konsekuensi/Biaya:** Diperlukan sinkronisasi status `isPurchasing` yang rapi pada blok `try-finally` di `ShopViewModel` agar tombol *Buy* selalu aktif kembali setelah request selesai atau gagal.

---

## ADR-5: Evaluasi Achievement Reaktif Lintas-Modul via AchievementTracker
Author: Jason

**Context:**
Berdasarkan FR-PCP-01, FR-PCP-02, FR-PCP-03, dan UI-07, enam *achievement* harus dievaluasi segera setelah peristiwa pemicunya terjadi dari modul mana pun (Modul A saat *Feed* atau kenaikan umur/CP, Modul B saat perubahan saldo koin, dan Modul C saat klaim hadiah ekspedisi), tanpa bergantung pada layar mana yang sedang terbuka, lalu menampilkan banner global dan memberikan hadiah koin.

**Decision:**
Dibuat komponen domain `AchievementTracker` (Modul C) yang menerima *abstract repository* terkait (`AchievementRepository`, `WalletRepository`, `PetRepository`, `ExpeditionRepository`) dan mendaftarkan *listener* pada perubahan state di repository pemilik data (`NFR-ARS-07`), serta mengekspos *stream/event* pembukaan *achievement* ke lapisan shell navigasi utama untuk menampilkan banner `UI-07` di layar mana pun.

**Rationale:**
Mengacu pada *Observer Pattern* dalam *Flutter Design Patterns and Best Practices* dan NFR-ARS-05/07, pengamatan reaktif berbasis *single source of truth* memastikan syarat seperti *Juragan* ($\text{balance} \ge 300$) atau *Tumbuh Dewasa* dievaluasi secara otomatis dan konsisten setiap kali data berubah, tanpa perlu menyisipkan kode pemeriksaan *achievement* secara tersebar di setiap `ViewModel` Modul A dan B.

**Rejected alternative:**
Memanggil pengecekan *achievement* secara manual dari setiap `ViewModel` (`PetViewModel`, `ShopViewModel`, `WalletViewModel`, `ExpeditionViewModel`). Opsi ini ditolak karena rawan terlewat pada transaksi lintas-modul (seperti uang saku pada `AdvanceTimeUseCase` di TC-08) dan meningkatkan kopling antar-`ViewModel`.

**Consequences:**
- **Keuntungan:** Setiap *achievement* dijamin hanya terbuka maksimal satu kali (`FR-PCP-01`), transaksi hadiah `"Pencapaian: <name>"` tercatat otomatis, dan banner `UI-07` selalu muncul di layar aktif mana pun.
- **Konsekuensi/Biaya:** Urutan evaluasi harus dijaga agar hadiah koin dari satu *achievement* (misalnya +50 dari *Keluarga Besar*) juga memicu evaluasi ulang *Juragan* apabila saldo mencapai $\ge 300$.

---

## ADR-6: Implementasi Group Twist pada Lapisan Domain (TW-01 & TW-03)
Author: Jason & Reno

**Context:**
Berdasarkan Appendix A, kelompok menerapkan aturan *group twist* yang memodifikasi aturan standar permainan: `TW-01` (penurunan *hunger* / kenaikan rasa lapar dua kali lipat pada malam hari pukul 22:00–05:59) dan `TW-03` (peliharaan menolak diberi makan apabila nilai *happiness* berada di bawah batas minimum), tanpa merusak struktur arsitektur NFR-ARS-01 s.d. NFR-ARS-11 maupun persistensi NFR-DAT-01.

**Decision:**
Seluruh aturan *group twist* diimplementasikan secara terpusat pada lapisan *Domain*—khususnya di dalam `AdvanceTimeUseCase` untuk kalkulasi *double hunger* malam hari (`TW-01`) dan `FeedPetUseCase` untuk validasi syarat *happiness* sebelum pemberian makan (`TW-03`)—dengan konstanta batas aturan yang didefinisikan secara eksplisit sesuai NFR-ARS-10.

**Rationale:**
Mengacu pada *Flutter Guide to App Architecture* dan NFR-ARS-01/10, menempatkan modifikasi aturan permainan di lapisan *Domain* menjaga agar *View* tetap pasif dan perubahan parameter aturan cukup dilakukan pada satu tempat tanpa menyentuh banyak berkas.

<<<<<<< HEAD
**Consequences:** Evaluation may run several times in a row; `evaluate()` handles this safely.
The flow is less explicit, so it must be explained during the defense.

## ADR-1: Strategi Penyimpanan dan Perhitungan Saldo Koin (Coin Balance)
Author: Bryan Thungadhi Jaya

**Context:**
Berdasarkan FR-TKO-05, FR-TKO-06, dan FR-TKO-07, setiap perubahan koin dari seluruh modul (Modul A, B, dan C) harus dicatat sebagai transaksi (`hour`, `amount`, `description`), dan saldo koin selalu bernilai `100 + jumlah seluruh transaksi` serta tidak pernah boleh negatif[cite: 11]. Selain itu, UI-02/03/04 mewajibkan nilai koin pada *app bar* selalu konsisten di setiap layar secara *real-time* (NFR-ARS-07) serta tersimpan secara persisten saat aplikasi ditutup (NFR-DAT-01)[cite: 4, 14, 15].

**Decision:**
Saldo koin disimpan secara eksplisit sebagai *cached state* (`int _balance`) di dalam `WalletRepositoryImpl` (mengimplementasikan `WalletRepository`) yang diperbarui secara atomik bersamaan dengan penambahan daftar `Transaction`, serta diverifikasi konsistensinya terhadap rumus `100 + sum(transactions)` saat proses pemuatan ulang (*restore*) dari `StorageService`[cite: 11, 14, 15].

**Rationale:**
Mengacu pada *Flutter Guide to App Architecture* (lapisan data sebagai *single source of truth* yang mengekspos *state* melalui `ChangeNotifier`/`Stream`), menyimpan saldo terhitung sekaligus menjaga sinkronisasinya di dalam satu *repository* tunggal (`WalletRepository`) membuat pembacaan saldo oleh seluruh layar (UI-02, UI-03, UI-04) dan pengecekan validasi (`FR-TKO-07`) berjalan dalam kompleksitas $O(1)$ tanpa perlu mengulang penjumlahan seluruh riwayat transaksi setiap kali UI di-render ulang[cite: 4, 11, 14].

**Rejected alternative:**
Menghitung saldo secara dinamis setiap kali *getter* `balance` diakses dengan menjumlahkan seluruh riwayat transaksi (`100 + transactions.fold(...)`) tanpa menyimpan nilai saldo. Opsi ini ditolak karena jika riwayat transaksi dipangkas atau semakin panjang seiring waktu permainan, perhitungan berulang pada setiap siklus *rebuild* widget menjadi kurang efisien dibandingkan pembaruan atomik di satu pintu (`WalletRepositoryImpl`).

**Consequences:**
- **Keuntungan:** Pembacaan saldo di *app bar* semua layar sangat cepat ($O(1)$), validasi penolakan `"Koin tidak cukup"` pada `WalletRepository` dan `BuyItemUseCase` menjadi langsung dan konsisten, serta mudah diaudit saat aplikasi dimuat ulang.
- **Konsekuensi/Biaya:** `WalletRepositoryImpl` wajib menjamin bahwa tidak ada jalur kode mana pun yang mengubah `_balance` tanpa menambahkan objek `Transaction` secara bersamaan, dan harus melakukan rekonsiliasi `100 + sum(transactions)` saat deserialisasi di `StorageService`[cite: 11, 15].

---

## ADR-2: Pemisahan Validasi Lokal dan Pencegahan Double-Submit pada Pembelian Toko
Author: Bryan Thungadhi Jaya

**Context:**
Berdasarkan FR-TKO-03, FR-TKO-08, dan NFR-UX-01, proses pembelian item di toko melibatkan panggilan asinkron ke `ShopService.purchase()` yang memiliki latensi 1 detik dan tingkat kegagalan 10% (SVC-01)[cite: 5, 10, 11, 15]. Namun, aturan bisnis mewajibkan penolakan validasi dasar (`"Bola maksimal 1"`, `"Koin tidak cukup"`, `"Tas penuh"`) terjadi seketika tanpa menghubungi server, sementara permintaan yang sedang berjalan ke server tidak boleh terkirim dua kali meski tombol *Buy* ditekan berulang kali (TC-12, TC-13, TC-26)[cite: 10, 11, 17, 18].

**Decision:**
Validasi berurutan (1–3) ditempatkan sepenuhnya di dalam `BuyItemUseCase` sebelum memanggil `ShopRepository.purchaseItem()`, sedangkan status *in-flight request* (`isPurchasing`) dikelola di dalam `ShopViewModel` untuk mengunci eksekusi ulang (*idempotency guard*) dan menonaktifkan tombol *Buy* pada `ShopScreen` selama proses berlangsung[cite: 3, 10, 11, 15].

**Rationale:**
Mengacu pada prinsip *Separation of Concerns* dalam *Flutter Design Patterns and Best Practices* dan NFR-ARS-01/05, aturan bisnis yang melibatkan lebih dari satu *repository* (`WalletRepository`, `InventoryRepository`, dan `ShopRepository`) harus berada di lapisan *Use-Case*, sementara *state* sementara antarmuka seperti indikator *loading* dan penguncian tombol merupakan tanggung jawab `ViewModel` agar *Use-Case* tetap murni dan mudah diuji[cite: 13, 14, 15].

**Rejected alternative:**
Menangani pengecekan stok, saldo, dan kapasitas tas langsung di dalam `ShopViewModel` atau di dalam `ShopRepositoryImpl`. Opsi di `ViewModel` melanggar NFR-ARS-01/05 karena membocorkan logika domain lintas-modul ke lapisan UI, sedangkan opsi di `ShopRepositoryImpl` melanggar NFR-ARS-05 karena membuat `ShopRepository` bergantung langsung pada `WalletRepository` dan `InventoryRepository`[cite: 13, 14].

**Consequences:**
- **Keuntungan:** Penolakan lokal (TC-12, TC-14) merespons secara instan tanpa *loading* maupun risiko gagal jaringan; `BuyItemUseCase` dapat diuji secara terisolasi menggunakan *fake repositories* (NFR-TST-01); dan *double-tap* (TC-26) tertahan di level `ShopViewModel` maupun `ShopScreen`[cite: 15, 17, 18].
- **Konsekuensi/Biaya:** Dibutuhkan koordinasi kontrak antar-modul pada `InventoryRepository` dan `WalletRepository` agar pengecekan kapasitas (`max 10`) dan pengurangan saldo bersifat atomik setelah `ShopRepository.purchaseItem()` berhasil[cite: 4, 10].
=======
**Rejected alternative:**
Menyisipkan logika pengecekan *twist* langsung di dalam *widget* UI (`Screen`) atau menyebar angka konstanta (*magic numbers*) di beberapa `ViewModel`. Opsi ini ditolak karena melanggar NFR-ARS-01 dan NFR-ARS-10 serta menyulitkan pengujian terisolasi.

**Consequences:**
- **Keuntungan:** Perubahan aturan akibat *twist* terisolasi rapi di kelas *Use-Case* terkait, mudah dibuktikan pada sesi *defense* (Appendix C), dan tidak mengganggu struktur lapisan data maupun presentasi.
- **Konsekuensi/Biaya:** Tim wajib menambahkan skenario pengujian unit khusus untuk memverifikasi perilaku `TW-01` dan `TW-03` di samping skenario dasar (NFR-TST-01).
>>>>>>> origin/Jason
