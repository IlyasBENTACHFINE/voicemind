# VoiceMind Brand Guidelines

> "VoiceMind" is a **working name** until trademark, domain and app-store availability are verified.

## Logo
- `logo-mark.svg`: app mark. A rounded square with a violet gradient, three white voice bars (speech) and a
  teal dot (an organized, "done" signal).
- `logo-wordmark.svg`: mark + wordmark ("Voice" in ink, "Mind" in primary).
- Clear space: at least 25% of the mark's width on every side. Minimum size: 20 px (mark), 96 px wide (wordmark).
- Don't: recolor the bars, rotate, add shadows, stretch, or place the gradient mark on busy photos.

## App icons
Generated from the same geometry by `scripts/generate_brand_assets.py` (Pillow, no SVG renderer needed):
- `apps/mobile/assets/brand/app_icon_1024.png`: iOS (no alpha) and the Android legacy icon
- `apps/mobile/assets/brand/app_icon_foreground.png`: Android adaptive foreground (66% safe zone) on a `#635BFF` background
- Platform sets: `cd apps/mobile && dart run flutter_launcher_icons`
- Website: `apps/website/public/{icon-512,apple-touch-icon,favicon-32}.png`
Splash: the app's Flutter splash screen draws the logo on the theme background (no extra native assets needed).
The native launch screen uses the platform default background color.

## Color
| Role | Hex | Use |
|---|---|---|
| Primary | `#635BFF` | actions, focus, links, mic button |
| Secondary | `#8B5CF6` | gradients, ideas |
| Accent | `#22C7A9` | success, "done", highlights |
| Light background | `#F8F9FC` | app/web background (light) |
| Dark background | `#101114` | app/web background (dark) |
| Light-theme text | `#181A20` | body text on light |
| Dark-theme text | `#F4F5F7` | body text on dark |
| Warning | `#F59E0B` | reminders, needs clarification |
| Error | `#EF4444` | destructive, errors |

Contrast: white on `#635BFF` = 4.6:1 (AA for text ≥ 14 px bold / 18 px). Use `#181A20` on Accent.

## Typography
System fonts for speed, privacy and full script coverage: SF Pro (iOS), Roboto (Android), with Noto Sans Arabic
for Arabic. Headlines bold/extra-bold with slight negative tracking; body regular, 1.5–1.7 line height.

## Voice & tone
Calm, clear, honest. Short sentences. Never over-promise: "Darija support is in beta", "AI can make mistakes:
review before saving". Speak to the user as "you". In French use "vous"; in Arabic use clear Modern Standard
Arabic for UI and allow Darija in examples.

## Motion
Gentle: a breathing halo on the mic and 200–300 ms fades and slides. Every animation respects "reduce motion".
