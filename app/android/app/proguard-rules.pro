# seporsee hanya menggunakan Google ML Kit Latin OCR (Bahasa Indonesia & Inggris).
# Abaikan referensi kelas opsional skrip CJK/Devanagari pada google_mlkit_text_recognition.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit memuat registrar dari manifest lewat refleksi saat proses dimulai.
-keep class com.google.mlkit.** implements com.google.firebase.components.ComponentRegistrar {
    public <init>();
}
