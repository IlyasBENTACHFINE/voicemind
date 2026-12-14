# App Store Privacy ("Nutrition Label") — DRAFT answers

> **DRAFT.** Verify against the final build and SDK configuration before submitting.

**Data used to track you:** None. (No ads, no cross-app tracking, no IDFA. Do not enable
Firebase ad features.)

**Data linked to you** (only for users who create an account / use cloud features):
| Apple category | Data | Purpose |
|---|---|---|
| Contact Info → Email Address | account email | App Functionality |
| User Content → Audio Data | voice recordings (cloud transcription) | App Functionality |
| User Content → Other User Content | transcripts, tasks, notes, events | App Functionality |
| Identifiers → User ID | account ID | App Functionality |
| Purchases → Purchase History | subscription status (RevenueCat) | App Functionality |
| Usage Data → Product Interaction | AI request counters | App Functionality (quotas) |

**Data not linked to you** (only if the user opts in to analytics):
| Diagnostics → Crash Data, Performance Data | Analytics |
| Usage Data → Product Interaction (anonymous events) | Analytics |

Also required: microphone usage description (present in Info.plist), account deletion in-app
(implemented), Sign in with Apple when Google sign-in is offered (implemented), privacy policy URL.
