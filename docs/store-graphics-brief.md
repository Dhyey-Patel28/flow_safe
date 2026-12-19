# Store graphics brief

Use this brief for any designer or image tool. Nothing here is final.

## What is needed
| Item | Size | Where |
| --- | --- | --- |
| App icon | 512x512 PNG, no transparency needed (Play) and 1024x1024 PNG, no transparency, no rounded corners (App Store) | Both stores |
| Feature graphic | 1024x500 PNG/JPG | Google Play |
| Phone screenshots | 2-8, 16:9 to 9:16, at least 320 px | Google Play |
| iPhone screenshots | 6.9 inch, 1320x2868 (check Apple's current list) | App Store |

## Feel
Calm, private, soft. Pastel and sage green, not clinical, not alarming. The app
must not look like a medical device or a fertility or contraception tool.
No brown. No cartoon blood. No stock-photo women. No cliches (calendar with a
heart, a pink drop alone).

## Palette (from the app)
- Cream background `#FFFBF8`
- Sage (primary) `#647663`, soft sage `#8DA38B`, navigation pill `#C2D1B9`
- Ink text `#1A1A1A`, dark sage `#4A5648`
- Soft rose accents for flow `#F8E8EC`, `#F2D4DC`, `#D4A3AE` (use sparingly)

## Ideas for the icon (pick one)
1. A rounded-square sage tile with a cream circle (a moon-like phase) and a small
   lock keyhole cut into it: "your cycle, kept private".
2. A cream tile with a sage ring made of 28 tiny dots and one soft rose dot.
3. A sage tile with a simple cream shield whose centre is a calendar-day circle.
It must read at 48 px: one shape, two or three colours, no text.

## Feature graphic idea
Cream background, the line "Private by design." in a rounded sans serif, a row of
three phone mockups (Today, Calendar, Insights), a small lock icon. Text:
"No account. No ads. Stays on your phone."

## Screenshot captions (one per screen, short)
1. Log your day in a few taps
2. Honest estimates, never a single date
3. Everything stays on your phone
4. Lock it with a PIN or Face ID / fingerprint
5. Encrypted backups only you can open
6. Share a summary with your doctor, only if you choose

## Prompt for an image generator (icon)
"A minimal app icon, 1024x1024, flat design, rounded-square background in muted sage
green (#647663), a single soft cream (#FFFBF8) circle in the centre like a moon, with a
small keyhole shape cut out of the circle. Calm, gentle, privacy theme. No text, no
gradients, no brown, no human figures, no blood drops. Clean vector style, high
contrast, legible at 48 pixels."

## Prompt for an image generator (feature graphic)
"Google Play feature graphic, 1024x500, soft cream background (#FFFBF8), muted sage
green (#647663) accents and pale rose (#F2D4DC) highlights. Left: the words 'Private by
design.' in a clean rounded sans-serif, with a smaller line 'No account. No ads. Stays on
your phone.' Right: three simplified phone silhouettes showing calm pastel app screens.
Minimal, calm, trustworthy. No brown, no cartoon blood, no stock photos."


## What has been made (December 2026)
- App icon: sage tile, cream moon with a keyhole, a thin cycle ring with one rose
  marker. Android adaptive (with themed monochrome) and iOS sizes are in the app;
  store copies are in `docs/store-assets/`.
- Google Play: six 1080x1920 screenshots in `docs/store-assets/play-screenshots/`
  and the 1024x500 feature graphic. Regenerate with
  `tool/brand/generate_icons_test.dart` and `tool/brand/generate_store_test.dart`.
- App Store screenshots are NOT made. Apple rejects Android devices and Android UI
  in screenshots, so they must be captured from the iOS app on an iPhone or the
  Simulator (6.9 inch, 1320x2868), then framed the same way.
