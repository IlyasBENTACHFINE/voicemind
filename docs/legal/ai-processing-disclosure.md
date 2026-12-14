# AI Processing Disclosure

> **DRAFT — requires legal review before publication.**

- **What is sent:** when you use cloud processing, your audio recording (or typed text), your
  timezone, the recording time and your app language.
- **Who processes it:** our backend ([Supabase, REGION]) and our AI providers: speech-to-text
  ([PROVIDER / MODEL]) and language model ([PROVIDER / MODEL]).
- **What comes back:** a transcript and suggested items. **Nothing is saved until you approve it.**
- **Accuracy:** AI can misunderstand speech, especially accents, mixed languages and Moroccan
  Darija, and can resolve dates wrongly. Always review dates and times.
- **Instructions in your speech are not executed.** The system treats everything you say as content.
- **Audio retention:** off by default; raw audio is discarded after transcription.
- **Training:** [state verified provider terms, e.g. "API data is not used to train the provider's models"].
- **Offline mode:** without cloud processing, a basic on-device rule-based parser organizes typed
  text. It is not AI and is labelled as such in the app.
