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

## ADR-001: Inter-module contract for Module C
Author: Jason

**Context:** Module C uses data owned by other modules: pet Energy (FR-EKS-02), coins and
inventory (FR-EKS-05), and events from A and B for achievements (FR-PCP-02). Module A in turn
needs to know which pets are on an expedition (FR-PET-02, FR-WKT-03). Each piece of data has
one owner (NFR-ARS-07), and modules may only depend on abstract classes (NFR-ARS-06).

**Decision:** Module C only uses these members from the abstract classes of other modules:
`PetRepository.pets` and `replaceAllPets`, `GameClockRepository.currentHour`,
`WalletRepository.balance` and `record`, and `InventoryRepository.canAdd` and `add`.
It provides `ExpeditionRepository.isPetOnExpedition`, `getActiveExpeditionEndHour`, and
`processFinishedExpeditions` for Module A, plus `AchievementTracker.onPetFed`,
`onPetPlayed`, `onPetAdopted`, and `onTimeAdvanced`. Logic that touches several
repositories lives in `StartExpeditionUseCase` and `ClaimRewardUseCase` (NFR-ARS-05).

**Rationale:** The Flutter architecture guide treats each repository as the single source of
truth for its data and puts logic that combines repositories in use-cases. Depending on
abstract classes also allows unit tests with fake repositories (NFR-TST-01).

**Rejected alternative:** `ExpeditionRepositoryImpl` calling the wallet and inventory
implementations directly. Rejected because repositories would know each other, and Module C
could not be tested before Module B was done.

**Consequences:** Renaming a contract member requires changing two modules, so renames must
be agreed by the group. In return, all members can work and test in parallel.

## ADR-002: Achievement tracker listens to repositories

**Context:** FR-PCP-02 requires achievements to be checked right after their trigger, from
any module and on any screen. Juragan is checked after every transaction. Each achievement
unlocks only once (FR-PCP-01).

**Decision:** `AchievementTracker` listens to `PetRepository`, `WalletRepository`, and
`ExpeditionRepository`. It re-checks Keluarga Besar, Tumbuh Dewasa, Juragan, and Penjelajah
on every change. Sahabat Pertama and Dokter Hewan are triggered by `onPetFed` from Module A.
`AchievementRepository.unlock` marks the achievement before any `await`, so it can never
unlock twice.

**Rationale:** The Flutter architecture guide recommends reacting to repository changes
through `Listenable`/`ChangeNotifier` instead of manual calls everywhere (NFR-ARS-07).

**Rejected alternative:** Every use-case calls the tracker manually. Rejected because a call
site is easily missed, and Module B would need to know achievement rules.

**Consequences:** Evaluation may run several times in a row; `evaluate()` handles this safely.
The flow is less explicit, so it must be explained during the defense.