# Store listing drafts (review before publishing)

Everything here must be re-checked against the shipped build and the stores' current rules at submission time.

## Short description (80 chars)
A free, private period tracker that keeps everything on your phone.

## Full description
FlowSafe is a free period tracker that works entirely on your phone. There is no account to make, no ads, no analytics and no crash reporting, and the app does not ask for internet permission.

- Log flow, pain, symptoms and notes in a few taps.
- See honest estimates: a wide window, not a single confident date, and a note when estimates may be less reliable.
- Your records are stored encrypted on your phone.
- Save an encrypted backup (.flowsafe) with a password only you know, and restore it later.
- Save a readable JSON or CSV file, or a short appointment summary, only when you choose to. Those files are not encrypted and are kept wherever you save them.
- Optional 6-digit PIN lock, with an optional fingerprint or face shortcut.
- Delete everything in one step.

FlowSafe gives rough estimates from the dates you log. It is not medical advice and must not be used as contraception.

## Play Data safety (draft answers)
- Does the app collect or share any user data? **No.** Data stays on the device; nothing is sent to the developer or third parties.
- Is data encrypted in transit? Not applicable (no network use). Data at rest is encrypted on the device.
- Can users request deletion? Yes, in the app (My Data → Delete All Data); nothing exists off the device.
- Permissions declared: `USE_BIOMETRIC` (optional unlock shortcut), `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED` (only for the optional daily reminder, off by default; Android restores it after a restart). No INTERNET permission in release builds (verify the merged release manifest of the signed bundle).
- Files the person chooses to save (CSV, JSON, appointment summary) are unencrypted and leave the app only where they choose; the encrypted backup is the protected option. The hosted privacy policy is at https://dhyey-patel28.github.io/flow_safe/PRIVACY (GitHub Pages, served from docs/).
- Health apps declaration: Period tracking. No health data leaves the device.

## Apple App Privacy (draft)
- Data Not Collected. Face ID usage description present (optional unlock shortcut). Encryption: uses standard on-device encryption and AES-GCM/Argon2id for backups; answer export-compliance questions from the final archive.
- iOS is unverified until tested on a Mac and a physical device.

## Screenshots
Use synthetic data only. Never screenshot a real log. Release builds block screenshots (FLAG_SECURE), so take them from a debug build.

## Support
Issues: https://github.com/Dhyey-Patel28/flow_safe/issues

## Still needed from the owner
- Final app icon and store graphics (see docs/store-graphics-brief.md).
- Licence: Apache-2.0 (LICENSE, NOTICE). Privacy policy URL: https://dhyey-patel28.github.io/flow_safe/PRIVACY
