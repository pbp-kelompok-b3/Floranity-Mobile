## AI Disclosure

Dokumen ini menjelaskan secara transparan penggunaan alat bantu kecerdasan buatan (*Artificial Intelligence*) selama pengembangan aplikasi **Floranity Mobile** (Flutter) dan integrasi *web service* **Django REST Framework (DRF)** pada Proyek Akhir Semester PBP (Kelompok B03).

---

### 1. Alat AI yang Digunakan dan Tujuan Penggunaan

| Alat AI | Pengguna / Modul | Tujuan Penggunaan |
| :--- | :--- | :--- |
| **Antigravity (Google DeepMind)** | Rama Sanjaya (`koleksi` — Koleksi & Katalog Tanaman) | Perancangan struktur modul Flutter, bantuan implementasi endpoint DRF (`TokenAuthentication`, CORS, validasi, *query optimization*), pembuatan komponen UI & form multi-langkah, generasi kode model `@JsonSerializable`, penulisan *unit/widget test*, audit redundansi kode, dan *debugging* error integrasi. |
| **ChatGPT (Codex, OpenAI)** | Syabil Wafi Ahdi (`journal` — Jadwal & Log Perawatan) | Membantu implementasi antarmuka Flutter dan migrasi endpoint Jadwal ke Django REST Framework (DRF), termasuk peninjauan izin akses. AI juga digunakan untuk membantu integrasi sesi Django berbasis cookie dan CSRF antar modul, pemisahan tampilan Beranda untuk tamu dan pengguna yang sudah masuk, peninjauan konsistensi UI/UX, serta diagnosis kegagalan widget test pada sinkronisasi jadwal, registrasi, dan navigasi dari Beranda. |
| **Claude** | Aksara Putra Fachruddin (`forum` — Forum & Observasi) | AI digunakan untuk mendeteksi kesalahan pada kode dart dan memberikan saran widget yang dapat digunakan untuk membuat suatu fitur pada modul forum. |
| **Codex (OpenAI)** | Fatih Naufal Habibilah (`akun` — Autentikasi & Profil) | Memindahkan alur daftar, masuk, keluar, dan pengelolaan profil dari web ke Flutter, mengintegrasikan sesi Django dan CSRF, serta menulis tes dan memperbaiki bug pada alur akun. |

---

### 2. Strategi Prompting & Alur Kerja

Agar kode yang dihasilkan tetap konsisten dengan arsitektur proyek dan tidak mengganggu pekerjaan anggota kelompok lain, pengembangan dilakukan dengan strategi berikut:

1. **Context-First Grounding:** Sebelum meminta generasi kode, konteks lengkap diberikan terlebih dahulu, meliputi kode backend Django dari Proyek Tengah Semester (`models.py`, `views.py`, `serializers.py`), dokumen materi Tutorial 07–10, rancangan desain UI, dan batasan ruang lingkup antar modul.
2. **Pengembangan Bertahap (Incremental & Commit-by-Commit):** Pengerjaan dipecah menjadi beberapa tahap kecil, sehingga setiap perubahan dapat ditinjau ulang sebelum melangkah ke tahap berikutnya.
3. **Isolasi Modul Ketat:** Prompt selalu membatasi perubahan hanya pada direktori modul masing-masing (misalnya `lib/koleksi/**` dan `test/koleksi/**`) untuk mencegah *merge conflict* dan menjaga stabilitas *workflow* CI/CD tim.
4. **Verifikasi Otomatis & Pengujian Langsung:** Setiap hasil implementasi wajib lolos `dart format`, `dart analyze`, seluruh `flutter test` / `python manage.py test`, serta uji langsung di browser/perangkat terhadap server Django.

---

### 3. Analisis Kritis: Keterbatasan AI dan Perbaikan Manual

AI mempercepat penulisan *boilerplate* dan eksplorasi solusi, tetapi tetap memiliki keterbatasan nyata yang membutuhkan evaluasi, koreksi, dan keputusan manual dari pengembang:

| No | Keterbatasan AI yang Ditemukan | Dampak Awal | Perbaikan Manual & Keputusan Pengembang |
| :--- | :--- | :--- | :--- |
| 1 | **Duplikasi Model & Redundansi Transisi** | Saat berpindah dari data preview (Tahap 1–2) ke API asli (Tahap 3), AI mempertahankan model ganda (`TanamanItem`/`SpesiesItem` bersamaan dengan model `@JsonSerializable` `Tanaman`/`Spesies`) serta cabang `usePreviewData` dan helper UI yang berulang di beberapa file. | Dilakukan audit kode menyeluruh secara manual, mengekstrak helper bersama (`koleksi_ui_helpers.dart`), lalu menyatukan seluruh widget dan pengujian ke satu sumber kebenaran (`Tanaman` & `Spesies`) hingga memangkas lebih dari 200 baris kode redundan. |
| 2 | **Layout Overflow pada Layar HP Sempit** | Kontrol paginasi pada `KatalogTab` awalnya disusun menggunakan `Row` horizontal yang mengalami *RenderFlex overflow* sebesar 178 px pada lebar layar `420px`. | Terdeteksi melalui *widget test* ukuran viewport seluler, lalu diperbaiki dengan mengganti `Row` menjadi `Wrap` yang responsif. |
| 3 | **Keterbatasan Eksekusi Jaringan & Lingkungan Lokal** | Agen AI tidak dapat menjalankan unduhan paket (`pub.dev`), `git push`, atau verifikasi visual interaktif secara penuh di lingkungan sandbox lokal. | Seluruh manajemen dependency (`flutter pub get`), sinkronisasi Git (`fetch`, `merge`, `push`, PR), inspeksi visual desain di Chrome, serta verifikasi alur end-to-end dengan backend Django dilakukan dan divalidasi langsung oleh pengembang. |
| 4 | **Hasil implementasi awal perlu diperiksa terhadap perilaku yang diharapkan** | Pada pengujian sinkronisasi Jadwal, aksi sync:Jakarta diharapkan tercatat setelah pengguna memasukkan kota dan memulai sinkronisasi. Hasil aktual menunjukkan daftar aksi kosong ([]). | |  Memberikan keluaran kegagalan pengujian kepada AI sebagai dasar diagnosis dan meminta revisi yang berfokus pada alur validasi kota serta pemanggilan sinkronisasi. |

---

### 4. Pernyataan Tanggung Jawab & Verifikasi

Seluruh kode yang dihasilkan dengan bantuan AI telah dibaca, dipahami, dimodifikasi sesuai kebutuhan domain **Floranity**, dan diverifikasi melalui:
- **Backend Django (`Floranity`):** semua automated test (`python manage.py test`) lulus dan terdeploy di PWS.
- **Mobile Flutter (`Floranity-Mobile` — modul `koleksi`):** `dart analyze` menghasilkan `No issues found!` dan semua *unit/widget test* (`flutter test`) lulus seluruhnya.
- Pengembang bertanggung jawab penuh atas arsitektur, kualitas, keamanan (tidak ada *secret*/API key yang di-commit ke repositori), serta pemahaman penuh terhadap kode saat sesi demo dan *live coding*.
- Status kelulusan seluruh pengujian untuk Journal, Jadwal, dan Beranda perlu diisi berdasarkan hasil CI atau pengujian lokal pada commit yang dikumpulkan.
- Pengembang bertanggung jawab atas peninjauan perubahan, keputusan integrasi, dan verifikasi hasil akhir sebelum pengumpulan.
