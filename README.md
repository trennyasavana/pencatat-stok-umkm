# Pencatat Stok UMKM (Offline)

Aplikasi mobile Flutter **100% offline** untuk membantu pemilik UMKM mencatat daftar barang, memantau stok terkini, menandai barang dengan stok menipis, serta mengelola riwayat stok masuk dan keluar tanpa memerlukan koneksi internet, backend, maupun sinkronisasi cloud.

## Fitur Utama & Aturan Bisnis (Pilihan C)

- **Kelola Barang (CRUD):** Tambah, lihat, ubah, dan hapus data barang (nama, satuan, batas stok minimum).
- **Kelola Mutasi Stok (CRUD):** Catat, ubah, dan hapus riwayat stok masuk (`IN`) dan stok keluar (`OUT`).
- **Ringkasan & Penanda Stok Menipis:** Menampilkan total barang, total unit stok, jumlah barang menipis, serta penanda khusus jika `currentStock <= minStock`.
- **Pencarian & Filter:** Cari barang berdasarkan nama, filter khusus stok menipis, serta filter riwayat mutasi (`Semua`, `Masuk`, `Keluar`).
- **Aturan Anti-Stok Negatif:** Sistem menolak pencatatan stok keluar, pengubahan mutasi, maupun penghapusan mutasi masuk apabila simulasi saldo stok akhir bernilai `< 0`.
- **Integritas Data Induk:** Barang yang sudah memiliki riwayat mutasi tidak dapat dihapus (`ON DELETE RESTRICT` + validasi Repository).
- **Persistensi Offline:** Seluruh data disimpan secara lokal di perangkat menggunakan SQLite (`sqflite`) dan tetap tersedia setelah aplikasi ditutup paksa dan dibuka kembali.

## Arsitektur MVVM & Alur Data

Proyek ini memisahkan tanggung jawab menjadi 4 lapisan utama:
- **View (`lib/view/`):** Menampilkan state dari `Provider` dan meneruskan aksi pengguna.
- **ViewModel (`lib/viewmodel/inventory_view_model.dart`):** Mengelola state (`ChangeNotifier`), loading, error, sukses, pencarian, filter, dan memanggil Repository.
- **Repository (`lib/data/repositories/`):** Kontrak `StockRepository` beserta implementasi `SqliteStockRepository` (dan `InMemoryStockRepository` untuk unit test cepat) yang menangani transaksi dan aturan bisnis.
- **SQLite Data Source (`lib/data/local/database_helper.dart`):** Konfigurasi database lokal, aktivasi `PRAGMA foreign_keys = ON`, dan skema tabel.

### Diagram Alur: Dari Tombol Simpan hingga Daftar Diperbarui

```mermaid
flowchart TD
    A[Pengguna menekan tombol Simpan di View] --> B[View memanggil InventoryViewModel.addMutation]
    B --> C[ViewModel set isSubmitting = true & notifyListeners]
    C --> D[ViewModel meneruskan ke SqliteStockRepository.addMutation]
    D --> E[Repository membuka transaksi SQLite via DatabaseHelper]
    E --> F{Validasi: qty > 0 & hasil simulasi stok >= 0?}
    F -- Tidak --> G[Lempar StockValidationException]
    G --> H[ViewModel set errorMessage & notifyListeners]
    H --> I[View menampilkan pesan kesalahan]
    F -- Ya --> J[INSERT ke tabel stock_mutations]
    J --> K[ViewModel muat ulang getProducts & getMutations]
    K --> L[ViewModel set successMessage & notifyListeners]
    L --> M[View memperbarui daftar barang, ringkasan, dan riwayat]
```

## Skema Database SQLite & Relasi

Database lokal bernama `pencatat_stok_umkm.db` dengan `PRAGMA foreign_keys = ON` dan dua tabel berelasi `1 : N`:

```mermaid
erDiagram
    products ||--o{ stock_mutations : "memiliki (ON DELETE RESTRICT)"
    products {
        INTEGER id PK "AUTOINCREMENT"
        TEXT name "NOT NULL"
        TEXT unit "NOT NULL"
        INTEGER min_stock "NOT NULL, DEFAULT 0, CHECK >= 0"
        TEXT created_at "NOT NULL (ISO-8601)"
    }
    stock_mutations {
        INTEGER id PK "AUTOINCREMENT"
        INTEGER product_id FK "NOT NULL -> products(id)"
        TEXT type "NOT NULL ('IN' atau 'OUT')"
        INTEGER qty "NOT NULL, CHECK > 0"
        TEXT note "NOT NULL, DEFAULT ''"
        TEXT created_at "NOT NULL (ISO-8601)"
    }
```

Stok terkini setiap barang (`current_stock`) dihitung secara konsisten melalui agregasi query `SUM(CASE WHEN type = 'IN' THEN qty ELSE -qty END)` pada tabel `stock_mutations`.

## Cara Menjalankan Proyek & Pengujian

### Prasyarat
- Flutter SDK (channel stable, Dart `>=3.4.0 <4.0.0`)
- Emulator Android / iOS atau perangkat fisik

### Menjalankan Aplikasi
```bash
flutter pub get
flutter run
```

*(Jika folder konfigurasi platform seperti `android/` belum tersedia di lokal, jalankan `flutter create .` terlebih dahulu tanpa menimpa isi folder `lib/` dan `pubspec.yaml`.)*

### Menjalankan Analisis & Tes Otomatis
```bash
flutter analyze
flutter test
```

Cakupan pengujian otomatis:
- `test/inventory_view_model_test.dart`: Menguji aturan anti-stok negatif (tambah, ubah, hapus mutasi), integritas hapus barang induk, pembaruan state ViewModel & ringkasan, serta pencarian/filter.
- `test/sqlite_stock_repository_test.dart`: Menguji CRUD SQLite nyata, agregasi stok, integritas `FOREIGN KEY`, aturan anti-stok negatif pada transaksi SQLite, serta persistensi data setelah database ditutup dan dibuka kembali.

## Hasil Uji Manual

> Diisi saat verifikasi akhir di perangkat/emulator sebelum pengumpulan.

| No | Skenario Pengujian | Langkah Singkat | Hasil yang Diharapkan | Status |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Mode pesawat penuh | Aktifkan mode pesawat, buka aplikasi, tambah barang & mutasi | Semua fitur berjalan normal tanpa koneksi internet | `[ ]` Belum diuji |
| 2 | CRUD Barang | Tambah, ubah, lalu hapus barang tanpa riwayat mutasi | Data tersimpan, diperbarui, dan terhapus setelah konfirmasi | `[ ]` Belum diuji |
| 3 | Integritas relasi hapus induk | Coba hapus barang yang sudah memiliki mutasi | Penghapusan ditolak dengan pesan kesalahan yang jelas | `[ ]` Belum diuji |
| 4 | Aturan anti-stok negatif | Catat keluar melebihi stok; ubah/hapus mutasi masuk yang membuat stok `< 0` | Seluruh operasi ditolak dan saldo stok tidak berubah | `[ ]` Belum diuji |
| 5 | Penanda stok menipis & filter | Atur stok akhir `<= min_stock`, aktifkan filter stok menipis & pencarian | Barang tertandai stok menipis dan muncul sesuai filter | `[ ]` Belum diuji |
| 6 | Persistensi tutup paksa | Tutup paksa aplikasi dari *recent apps*, lalu buka kembali | Seluruh barang, stok terkini, dan riwayat mutasi tetap utuh | `[ ]` Belum diuji |