# Bantuan IT Mandiri — by Ance Pholang

Aplikasi bantuan perbaikan mandiri untuk karyawan: panduan langkah demi langkah,
kamus error, alat diagnosa jaringan, dan laporan cepat ke IT.

## Isi repo
| Bagian | Fungsi |
|---|---|
| `index.html`, `manifest.json`, `sw.js`, `icon-*.png` | Versi HP (PWA) — dihosting Vercel |
| `update.txt`, `BantuanIT.hta`, `engine.ps1`, `*.bat`, `ikon.ico` | Sumber **update otomatis** aplikasi PC |

> Daftar IP server (`servers.txt`) dan `pengaturan.txt` **tidak pernah** di-upload ke sini.

## Cara update aplikasi PC
1. Ubah aplikasi, lalu naikkan `APP_VERSI` di `BantuanIT.hta` (mis. `2.1.0`).
2. Jalankan `BUAT-UPDATE.bat` → terbentuk folder `update` berisi file + `update.txt` (kode SHA256).
3. Upload **seluruh isi** folder `update` ke halaman utama repo ini (timpa yang lama).
4. PC user mengecek sekali sehari dan menampilkan tombol **Perbarui**. File yang kode SHA256-nya
   tidak cocok akan ditolak.

Aktifkan **2FA (verifikasi dua langkah)** di akun GitHub — siapa pun yang bisa mengubah repo ini
bisa mengirim update ke semua PC kantor.
