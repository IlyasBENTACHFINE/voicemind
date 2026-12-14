# Speech fixtures (synthetic voices)

Used by `test/native/offline_whisper_native_test.dart` (real whisper.cpp).

| File | Text | Voice | License of the voice |
|---|---|---|---|
| `en.wav` | "Remind me to call Sarah tomorrow at five pm. Buy milk, eggs and bread." | Piper `en_US-ljspeech-medium` | LJ Speech dataset, **public domain** |
| `ar.wav` | "غدا في الساعة العاشرة اجتماع مع الفريق. اشتري الحليب والخبز." | eSpeak NG `ar` (formant synthesis) | eSpeak NG is GPL-3.0; the generated audio is program output, not a copy of the program |
| `fr.wav` | "Demain à dix heures, rendez-vous chez le dentiste. Acheter du pain et du lait." | Piper `fr_FR-siwis-medium` | SIWIS dataset, **CC BY 4.0** — attribution: SIWIS French Speech Synthesis Database (Honnet et al.), via rhasspy/piper-voices |
| `es.wav` | "Mañana a las nueve tengo una reunión con el equipo. Comprar leche y pan." | Piper `es_ES-davefx-medium` | **CC0** |

All files are 22.05 kHz mono 16-bit PCM on purpose: the app must resample
them to 16 kHz before inference, so the tests also cover that path.

Synthetic voices are much cleaner than real phone recordings and say
nothing about accents or Moroccan Darija. They prove the pipeline works
end to end; they are **not** an accuracy benchmark. No real Darija
recordings are included yet (see NEXT_STEPS.md).
