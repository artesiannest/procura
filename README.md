# PROCURA — GitHub Pages + Supabase

Versi 2.0: aplikasi pengadaan dengan login Supabase Auth, database bersama, enam peran, dokumen privat, dan pemeriksaan aturan bisnis di Edge Function. Tidak memerlukan Render, Vercel, atau server Node.js untuk hosting frontend.

## Isi paket
- `src/`: frontend React + Vite, responsif desktop/tablet/ponsel.
- `supabase/01-schema.sql`: tabel, RLS, fungsi simpan atomik, audit, bucket privat.
- `supabase/02-bootstrap.sql`: perusahaan awal dan admin Bos Keren.
- `supabase/03-member.sql`: mendaftarkan akun yang sudah dibuat ke perusahaan/peran.
- `supabase/functions/procura-api/index.ts`: API terautentikasi.
- `supabase/functions/_shared/`: aturan pengadaan dan penyaringan data server.
- `.github/workflows/pages.yml`: build dan deployment GitHub Pages.
- `PANDUAN-INSTALASI.md`: langkah lengkap dari nol.

## Mulai
Ikuti PANDUAN-INSTALASI.md. Urutan: buat proyek Supabase → SQL 01 → buat akun Auth → SQL 02 → deploy Edge Function → konfigurasi GitHub Variables → GitHub Actions Pages.

Akun admin awal: `demosys@gmail.com`, nama **Bos Keren**. Buat sendiri password pada Supabase Authentication. Jika menggunakan password demo yang telah Anda pilih, isi `Demo123!` di Authentication. Password tidak ditanam dalam kode dan paket tidak membuat akun Auth secara diam-diam.

## Fitur yang terhubung
PR dan approval Manager → Finance, RFQ, penawaran dan Procura Score, PO, penerimaan parsial/rusak, invoice 3-way match, pencatatan pembayaran, vendor dan onboarding, evaluasi, kontrak, anggaran, laporan XLSX/PDF, pengaturan, keanggotaan akun, serta multi-workspace sesuai keanggotaan.

Ask Procura menghitung jawaban dari data yang memang diizinkan untuk akun. Tidak memakai model AI generatif atau API berbayar.

## Model data dan akses
Data modul disimpan sebagai **snapshot JSONB per perusahaan** di `procura_workspaces`, bukan satu tabel per modul. `procura_members` menyimpan role dan hubungan vendor per user Auth. `procura_events` menyimpan jejak perubahan permanen; ringkasan audit aplikasi dibatasi 150 entri. Ini cocok untuk pemasangan awal skala kecil. Snapshot dibatasi 8 MB, masing-masing koleksi maksimal 3.000 baris. Untuk volume besar perlu migrasi ke tabel modul terpisah dan pagination server.

Browser tidak mendapat hak SELECT/INSERT/UPDATE langsung pada tabel. Edge Function memverifikasi JWT melalui Supabase Auth, memeriksa anggota aktif, menjalankan aturan bisnis di server, lalu memanggil RPC service-only. Snapshot tidak dapat dikirim bebas oleh browser. RPC memakai row lock dan nomor revisi untuk mencegah perubahan saling menimpa. Secret/service-role hanya dibaca dari environment server bawaan Supabase.

- Admin: seluruh modul dan pengaturan anggota yang sudah ada.
- Procurement: operasional pengadaan dan vendor.
- Finance: approval keuangan, invoice, pembayaran, anggaran.
- Manager: PR, approval tahap pertama, laporan dan anggaran.
- Employee: hanya PR miliknya berdasarkan ID Auth, bukan kesamaan nama. Ringkasan anggaran tersedia untuk pengajuan.
- Vendor: RFQ yang mengundangnya, penawaran sendiri, PO/penerimaan/invoice/kontrak/evaluasi miliknya. Tidak menerima PR internal, anggaran, pengguna atau audit internal.

Peran internal Admin/Procurement/Finance/Manager bekerja pada ruang perusahaan yang sama; akses tidak dibatasi per departemen. Persetujuan memakai peran, belum mewajibkan orang berbeda untuk pemohon dan penyetuju. Admin dapat melakukan tahapan dengan urutan tetap. Pengadaan mengikuti alur persetujuan, tetapi kebijakan organisasi tambahan harus ditetapkan sebelum pemakaian operasional.

## Sinkronisasi dan dokumen
Penyimpanan menunggu konfirmasi server. Data diperbarui setiap 15 detik serta ketika jendela kembali aktif; bukan Realtime subscription. Tidak ada mode offline atau antrean simpan lokal. Sesi login tersimpan pada browser, data perusahaan tidak disimpan di localStorage.

Dokumen masuk bucket **privat** `procura-documents`, maksimum 300 KB per file (PDF/PNG/JPG), maksimal 5 lampiran per formulir. Format dan signature file diperiksa server; tidak ada antivirus. Download diperiksa berdasarkan data yang boleh dibaca akun, lalu diberikan signed URL 60 detik. File tidak otomatis dihapus ketika lampiran dilepas; administrator membersihkan berkas yatim di Storage setelah memeriksa referensi. Jangan mengubah bucket menjadi publik.

## Pengguna dan perusahaan
Akun dibuat/reset password melalui Supabase Authentication. SQL 03 menghubungkan akun ke perusahaan. Form Pengguna mengedit nama/peran/departemen/status dan vendor terkait dari anggota yang sudah ada. Form tidak membuat user palsu atau mengirim undangan. Untuk anggota baru, tombol Panduan Anggota menjelaskan langkah provisioning.

Perusahaan tambahan dibuat administrator database dengan format yang sama seperti 02-bootstrap, memakai UUID berbeda. Hubungkan akun melalui procura_members; pilihan perusahaan hanya menampilkan perusahaan yang memang dapat diakses. Tidak ada pendaftaran perusahaan publik.

## Data contoh dan migrasi
Workspace dimulai kosong dengan lima pos anggaran awal sebagai contoh konfigurasi. Ganti nominal di menu Anggaran sebelum memasukkan transaksi. Untuk mencoba data fiktif lengkap: Pengaturan → Data Demo → Isi Data Demo Sistem. Hanya admin, hanya workspace yang belum memiliki PR/PO/vendor. Tidak menimpa data lama; setelah terisi tombol akan ditolak server.

Data localStorage versi PROCURA lama tidak otomatis diimpor. Ekspor cadangan JSON versi lama untuk arsip; impor langsung ke versi ini belum disediakan. Ekspor JSON pada versi ini adalah snapshot data yang dapat diakses, bukan pengganti backup penuh database/Auth/Storage.

## Batas fungsi
- Pencatatan pembayaran tidak mentransfer uang; PO dikirim berarti mencatat status, tidak mengirim email otomatis.
- Verifikasi vendor adalah pemeriksaan manual, bukan pemeriksaan ke instansi/bank.
- PDF memakai Cetak browser → Simpan sebagai PDF; Excel menghasilkan XLSX.
- Belum ada cicilan pembayaran, tanda tangan digital, antivirus, MFA wajib, atau pemulihan password di frontend. Gunakan pengelolaan akun Supabase.
- Tidak ada password default di aplikasi, tidak ada role switcher dan tidak ada akses publik ke dashboard.

## Pengembangan dan verifikasi
Node.js 22.12+ atau 24 LTS. Jalankan `npm ci`, `npm test`, `npm run test:security`, `npm run build`. `npm run prepare:supabase` menyalin aturan domain frontend ke Edge shared dan menghasilkan ulang bootstrap; jalankan setelah perubahan domain, sebelum deploy Edge. SQL bootstrap yang dihasilkan tidak boleh dijalankan terpotong.

Uji keamanan memakai PostgreSQL PGlite dan adapter Supabase terkontrol untuk menjalankan handler Edge: RLS/grants, JWT invalid, perusahaan asing, role palsu, kepemilikan ID, urutan approval, konflik revisi, pencabutan akses, dokumen dan audit. Ini bukan uji koneksi ke proyek Supabase Anda. Setelah pemasangan, lakukan checklist penerimaan di panduan.
