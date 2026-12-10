# Skrip Utilitas seporsee (`scripts/`)

Seluruh skrip otomasi CLI terpusat di direktori ini agar pengembang di Linux, macOS, WSL, Git Bash, maupun Windows PowerShell cukup menjalankan satu perintah tanpa merangkai command satu per satu.

| Berkas | Lingkungan | Contoh Pemakaian |
| --- | --- | --- |
| [seporsee.sh](seporsee.sh) | Linux, macOS, WSL, Git Bash | `./scripts/seporsee.sh setup` · `./scripts/seporsee.sh dev` · `./scripts/seporsee.sh test-all` · `./scripts/seporsee.sh docker-up` |
| [seporsee.ps1](seporsee.ps1) | Windows PowerShell 5.1 & 7+ | `.\scripts\seporsee.ps1 setup` · `.\scripts\seporsee.ps1 dev` · `.\scripts\seporsee.ps1 test-all` · `.\scripts\seporsee.ps1 docker-up` |
| [compress-knowledge-pdf.py](compress-knowledge-pdf.py) | Python 3 (PyMuPDF + Pillow) | `python -B scripts/compress-knowledge-pdf.py input.pdf output.pdf` (kompresi PDF RAG sebelum unggah R2 tanpa merusak lapisan teks) |

Jalankan `help` (`./scripts/seporsee.sh help` atau `.\scripts\seporsee.ps1 help`) untuk melihat seluruh subperintah yang tersedia.
