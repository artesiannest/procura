# Panduan PROCURA — GitHub Pages + Supabase

Tidak perlu Render. Anda memerlukan akun GitHub, proyek Supabase, Node.js dan koneksi internet untuk deployment Edge Function. Paket ini belum terhubung ke proyek Supabase Anda sampai konfigurasi berikut selesai.

## 1. Buat proyek Supabase khusus PROCURA
1. Buat proyek baru, misalnya `procura`.
2. Periksa nama proyek di bagian atas dashboard. Jangan menjalankan SQL pada database RAB, BUMDes atau Kota ABCD.
3. Buka SQL Editor → New query.
4. Buka `supabase/01-schema.sql` menggunakan Notepad. Salin SELURUH file, lalu Run. Tabel dibuat dengan awalan `procura_`.
5. Jika muncul pesan bucket sudah publik, periksa bucket `procura-documents` dan jadikan privat sebelum mengulangi SQL. Jangan mengubah bucket produk lain.

## 2. Buat akun admin dan perusahaan
1. Buka Authentication → Users → Add user → Create new user.
2. Email: `demosys@gmail.com`.
3. Masukkan password pilihan Anda. Untuk akun demo sesuai permintaan Anda gunakan `Demo123!`.
4. Aktifkan konfirmasi email akun bila tersedia agar akun langsung dapat login.
5. SQL Editor → New query. Jalankan SELURUH `supabase/02-bootstrap.sql`.
6. Akun tersebut menjadi admin perusahaan PT Arunika Nusantara dengan nama **Bos Keren**.

File 02 tidak mengubah password, tidak menimpa perusahaan yang sudah ada, dan tidak mengganti keanggotaan yang sudah ada. Jika memakai email admin berbeda, ganti string email pada file 02 sebelum Run.

## 3. Deploy Edge Function (wajib)
Frontend memakai fungsi `procura-api`. SQL saja belum cukup.

Ekstrak ZIP. Di File Explorer, buka folder yang berisi package.json. Klik kolom alamat, ketik `powershell`, Enter. Jalankan satu per satu:

```powershell
node -v
npm.cmd ci
npx.cmd supabase@latest login
```

Login CLI membuka proses autentikasi Supabase; selesaikan sendiri melalui browser/terminal. Jangan menyalin access token ke chat.

Di dashboard Supabase, salin **Project ID/Reference ID** (bukan URL dan bukan password database). Ganti placeholder berikut:

```powershell
npx.cmd supabase@latest link --project-ref PROJECT_ID_ANDA
npx.cmd supabase@latest functions deploy procura-api --no-verify-jwt
```

Jika link meminta password database, isi hanya di terminal Anda. Jangan mengirimkannya ke chat.

`--no-verify-jwt` mematikan pemeriksaan JWT gateway lama; fungsi TETAP mewajibkan token login dan memverifikasinya langsung melalui Supabase Auth getUser sebelum membaca database. Ini mendukung konfigurasi key Supabase modern. Jangan menghapus pemeriksaan getUser pada kode.

SUPABASE_URL dan SUPABASE_SERVICE_ROLE_KEY tersedia sebagai environment bawaan Edge Function. Tidak perlu memasukkan service-role ke GitHub maupun frontend. Jika deploy gagal pada jaringan Anda, lihat pesan CLI; jangan mengganti nama fungsi. Seluruh folder `functions/_shared` harus ikut deploy melalui CLI.

## 4. Jalankan lokal (opsional)
Dari pengaturan API Supabase, ambil Project URL dan publishable key/anon key. Jangan gunakan secret atau service_role.

```powershell
Copy-Item .env.example .env.local
notepad .env.local
```

Isi:

```env
VITE_SUPABASE_URL=https://PROJECT-ID.supabase.co
VITE_SUPABASE_ANON_KEY=KEY_PUBLISHABLE_ATAU_ANON_ANDA
```

Simpan, lalu:

```powershell
npm.cmd run dev
```

Buka URL localhost dari terminal. Login memakai akun admin. Setelah mengubah .env.local, restart server dev. Jika lokasi ekstraksi memiliki spasi, gunakan tanda kutip saat cd, contohnya:

```powershell
cd "$HOME\Downloads\PROCURA-GitHub-Supabase"
```

## 5. Upload ke GitHub
1. Buat repository baru `procura` (public untuk skema Pages gratis yang memerlukan repository publik).
2. Upload ISI folder hasil ekstraksi. `package.json` harus berada langsung di root repository.
3. Sertakan src, public, scripts, tests, supabase, package-lock.json, file konfigurasi, serta `.github/workflows/pages.yml`.
4. Jangan unggah node_modules, .env.local, file token, atau password.
5. Pastikan nama workflow tepat **pages.yml**, tanpa titik tambahan menjadi `pages.yml.`.
6. Jika .github tidak ikut upload, Add file → Create new file → ketik `.github/workflows/pages.yml`, lalu salin isi dari paket dan Commit changes.

## 6. Hubungkan GitHub Variables
Repository → Settings → Secrets and variables → Actions → Variables → New repository variable.

| Nama | Isi |
|---|---|
| VITE_SUPABASE_URL | Project URL Supabase |
| VITE_SUPABASE_ANON_KEY | Publishable key/anon key |

Workflow menggunakan `vars`, jadi isi pada tab Variables. Kedua nilai memang dipakai bundle frontend. Service-role/secret key tidak boleh dimasukkan.

## 7. Aktifkan Pages dan build
1. Settings → Pages → Build and deployment → Source → **GitHub Actions**.
2. Buka Actions → **Deploy PROCURA** → Run workflow → branch main → Run workflow.
3. Tunggu build dan deploy hijau.
4. Buka alamat dari Settings → Pages.

Contoh pola alamat (bukan URL yang sudah diterbitkan):
`https://USERNAME.github.io/procura/`

Jangan memakai Deploy from a branch untuk source React ini. Halaman kosong yang masih memanggil `/src/main.tsx` menandakan source belum dibangun. Workflow harus menerbitkan folder dist.

## 8. Konfigurasi Auth URL
Supabase → Authentication → URL Configuration → Site URL: isi URL Pages Anda, simpan. Login password memakai endpoint Auth, bukan login ChatGPT. Paket belum memiliki reset password frontend atau OAuth; redirect tambahan tidak diperlukan untuk login password biasa ini.

## 9. Coba data fiktif
1. Login sebagai Bos Keren.
2. Pengaturan → Data Demo → **Isi Data Demo Sistem**.
3. Konfirmasi. Data contoh hanya ditambahkan bila belum ada PR, PO dan vendor.
4. Periksa dashboard: 124 vendor, 12 permintaan menunggu approval, nilai PO contoh Rp428.500.000.
5. Seluruh data ini fiktif. Nominal awal lima anggaran juga contoh; ubah melalui Anggaran sebelum memasukkan transaksi usaha.

Tidak ada menu berganti peran bebas. Gunakan akun berbeda untuk menguji Manager/Finance/Employee/Vendor.

## 10. Tambahkan pengguna
1. Authentication → Users → Add user. Buat email/password anggota, konfirmasi email.
2. Buka `supabase/03-member.sql`.
3. Ganti target_email, target_name, target_role dan target_department.
4. Bila role vendor, isi target_vendor dengan ID vendor dari database/perusahaan tersebut. Contoh vendor demo pertama `v0` setelah data contoh ditambahkan.
5. Jalankan SELURUH file. Login menggunakan akun anggota itu.
6. Setelah anggota terdaftar, Admin dapat mengedit peran/nama/status dan vendor terkait melalui menu Pengguna. Menonaktifkan anggota mencabut akses perusahaan di server, tidak menghapus akun Auth.

Untuk melihat ID vendor di SQL Editor:
```sql
select v->>'id' as id, v->>'name' as nama
from public.procura_workspaces p,
jsonb_array_elements(p.state->'vendors') v
where p.id='f77a8fcb-b73e-477c-bdf6-191bf6596430';
```

Nama bisa diubah, tetapi kepemilikan PR Employee mengacu ID Auth. Riwayat nama yang sudah tercatat tidak ditulis ulang.

## 11. Pemeriksaan setelah online
- Login admin di laptop, buat PR.
- Buka browser/perangkat kedua dengan akun yang diizinkan, tunggu sampai 15 detik atau aktifkan kembali jendela. PR harus muncul sesuai akses.
- Akun Manager menyetujui, lalu Finance. Finance tidak bisa melompati Manager.
- Buat RFQ dari PR disetujui, tambah penawaran dan pilih vendor, buat PO → Finance setujui → Procurement tandai dikirim.
- Catat penerimaan termasuk kerusakan. Invoice yang melebihi barang layak atau harga PO tidak boleh diverifikasi.
- Upload PDF/PNG/JPG kecil, simpan lalu download. Dokumen disajikan melalui tautan sementara, bukan bucket publik.
- Employee hanya melihat PR sendiri; Vendor hanya data yang terkait vendor tersebut.
- Nonaktifkan anggota dari admin; akun tersebut harus ditolak saat permintaan server berikutnya.

## 12. Jika ada masalah
| Gejala | Periksa |
|---|---|
| Failed to fetch / Edge tidak ditemukan | Edge Function procura-api sudah deploy di Project ID yang sama; URL dan koneksi benar |
| 401 / sesi berakhir | Login kembali; verifikasi deploy dengan --no-verify-jwt dan kode getUser tetap ada |
| Akun belum memiliki keanggotaan | SQL 02/03 dijalankan pada proyek dan email yang benar |
| Invalid login credentials | Akun Auth ada, password benar, email terkonfirmasi |
| relation does not exist | SQL 01 belum dijalankan utuh |
| Data berubah di perangkat lain | Muat ulang lalu ulangi input; jangan menimpa revisi perangkat lain |
| Website kosong | Source Pages GitHub Actions, file pages.yml tanpa titik tambahan, Actions build/deploy hijau |
| Konfigurasi belum diisi | Tambahkan Variables GitHub lalu ulang build |
| Dokumen gagal upload | PDF/PNG/JPG asli <=300 KB, bucket privat tersedia |

Jika mengubah domain.ts: jalankan `npm.cmd run prepare:supabase`, uji, upload source baru dan deploy ulang Edge. Push frontend saja tidak memperbarui aturan server.
