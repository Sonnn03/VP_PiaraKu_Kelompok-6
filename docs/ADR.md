# Architectural Decision Records (ADR)

## ADR-001: Pemisahan Business Rules ke dalam Domain Use Cases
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