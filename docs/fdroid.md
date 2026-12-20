# F-Droid suitability

Assessed 2026-12-19 against the
[F-Droid inclusion policy](https://f-droid.org/docs/Inclusion_Policy/).
F-Droid is optional and not a release prerequisite.

| Requirement | Status |
|---|---|
| Free, OSI-approved licence | Yes. Apache-2.0 (`LICENSE`, `NOTICE`). |
| Public source and build instructions | Yes. The repository is public; the README has the build steps. |
| No proprietary or tracking dependencies | Yes. No Firebase, Crashlytics, Sentry, ad or analytics SDKs, and no Google Play Services dependency. |
| Dependency licences | All 132 hosted Dart packages in `pubspec.lock` were checked by reading their licence files: 131 are permissive (110 BSD, 15 MIT, 6 Apache-2.0); the exception is `dbus` (MPL-2.0, Linux-only, not part of an Android build). |
| No network permission needed | Yes. The release manifest declares no INTERNET permission. |
| Reproducible from source | Not yet verified. |

## Open points

1. **Encrypted SQLite binary.** The `hooks:` block in `pubspec.yaml` selects
   the SQLite3MultipleCiphers build of `package:sqlite3`. That library is
   a prebuilt binary (to be confirmed with a clean build on F-Droid tooling). F-Droid builds everything
   from source on its own servers without network access at that step, so it
   would need either a vendored source build or an accepted recipe. This is
   the main blocker and needs a test build on F-Droid's tooling.
2. **Flutter SDK.** F-Droid supports Flutter apps, but the exact SDK version
   must be pinned in the build recipe.
3. **Signing.** F-Droid signs with its own key unless reproducible builds are
   set up, in which case the upload key's signature can be matched. Decide
   which before submitting, because users cannot switch between a Play-signed
   and an F-Droid-signed install without uninstalling.
4. **Anti-features.** None expected. The app has no ads, tracking or
   non-free network services.

Next step if wanted: open a merge request to fdroiddata with a metadata file
and run `fdroid build` locally. Until the SQLite point is resolved, do not
promise F-Droid availability.
