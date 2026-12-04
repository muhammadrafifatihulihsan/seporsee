# Pedoman interaksi UI seporsee

Gunakan pedoman ini ketika merancang, mengimplementasikan, atau meninjau UI Android dan web. Pada spesifikasi fitur, tandai tindakan yang mengubah data, membuka akses, atau menimbulkan kehilangan data. Tentukan cara pengguna memahami dampak dan memulihkan kesalahan.

## Label dan bantuan

- Gunakan label tindakan yang terlihat untuk aksi utama atau berdampak besar, seperti **Simpan hasil** dan **Hapus akun**. Setiap tombol ikon harus punya nama aksesibel. Tambahkan tooltip singkat untuk ikon yang maknanya perlu dijelaskan, seperti **Edit porsi** di samping angka hasil pemindaian.
- Tampilkan informasi penting di layar sebelum pengguna bertindak. Contohnya, jelaskan bahwa angka gizi adalah perkiraan, nyatakan apa yang akan dihapus, dan letakkan pesan kesalahan di dekat input terkait.
- Di web, tooltip dapat terlihat lewat hover dan fokus keyboard. Pengguna bisa menutupnya dengan Escape tanpa kehilangan fokus. Pada layar sentuh, sediakan label atau bantuan yang dapat diketuk untuk arti tindakan yang sulit dikenali. Gunakan popover atau panel bantuan berlabel jika isinya bisa diklik atau panjang. [Panduan tooltip W3C](https://www.w3.org/WAI/ARIA/apg/patterns/tooltip/)

## Konfirmasi sesuai dampak

| Dampak | Pola | Contoh bila fiturnya tersedia |
| --- | --- | --- |
| Rutin atau mudah diperbaiki | Jalankan langsung dan berikan umpan balik yang sesuai. | Edit porsi atau ubah filter riwayat. |
| Berdampak dan benar-benar dapat dipulihkan | Jalankan dan sediakan **Urungkan** atau **Pulihkan**. Konfirmasi sebelum menjalankan jika pemulihan belum didukung. | Keluarkan sebuah hasil dari riwayat ketika data dapat dipulihkan. |
| Permanen atau berisiko besar | Tinjau objek dan dampaknya, lalu minta konfirmasi eksplisit. Untuk dampak luas seperti menghapus akun beserta datanya, pisahkan peninjauan dampak dari tindakan akhir. | Tinjau data yang terdampak, lalu pilih **Hapus akun** pada langkah konfirmasi. |

Pada dialog, sebutkan objek dan akibatnya, sediakan **Batal**, dan beri tombol akhir nama yang sesuai dengan tindakannya. Untuk konfirmasi destruktif, arahkan fokus awal ke pilihan aman seperti **Batal**. Saat ditutup, kembalikan fokus ke pemicu atau kontrol terdekat yang masih tersedia. Satu dialog yang jelas cukup bila risikonya dapat dijelaskan di dalamnya. [Panduan dialog modal W3C](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/)

Pembatalan sebelum konfirmasi harus mempertahankan data. Selama permintaan berjalan, tampilkan status dan cegah pengiriman ganda. Tampilkan keberhasilan setelah hasil operasi diketahui. Jika terjadi kegagalan, pertahankan masukan dan jelaskan cara mencoba lagi jika aman. Validasi izin dan perubahan data di server sesuai [baseline keamanan](security-baseline.md).

## Bukti review

- Uji nama aksesibel, bantuan lewat sentuhan atau keyboard yang relevan, pembesaran teks, dan fokus saat dialog dibuka serta ditutup.
- Untuk tindakan berisiko, uji batal tanpa perubahan, konfirmasi tepat satu kali, status tertunda, respons gagal, serta pemulihan jika tersedia. Uji langkah konfirmasi akhir terpisah ketika tindakan menghapus akun atau berdampak luas.
- Gunakan tes widget atau komponen untuk perilaku lokal dan uji alur yang relevan untuk perubahan data. Pada Android, sertakan pemeriksaan TalkBack untuk kontrol atau dialog yang ditambahkan. Catat hasil yang dijalankan di PR. [Panduan aksesibilitas Flutter](https://docs.flutter.dev/ui/accessibility)

Untuk tugas Flutter, pilih skill `flutter-ui-patterns`, `flutter-accessibility`, atau `flutter-add-widget-test` sesuai kebutuhan. Untuk web, gunakan `accessibility-engineering` atau `web-design-guidelines`. Lokasi dan cara memuatnya ada di [panduan alat agen](development-workflow.md#alat-agen).

Pola ini merujuk pada penggunaan tooltip sebagai bantuan tambahan dan dialog konfirmasi untuk tindakan berisiko di [UI Design System bikinportofoliomu](https://github.com/muhammadrafifatihulihsan/bikinportofoliomu-saas-platform/blob/df4faba4a3515c84f9c6022a5d9f98f3a777401d/docs/UI-DESIGN-SYSTEM.md#6-planned-components).
