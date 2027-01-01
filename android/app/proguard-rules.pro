# Optional non-Latin ML Kit text recognizers referenced by google_mlkit_text_recognition
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Preserve Dipnot native Android widget provider and entrypoints
-keep class com.leita.dipnot.** { *; }
