# Notchy Dive update feed

Build payloads for the in-app updater in Notchy Dive.

- `manifest.json` — what the app fetches. Highest `build` wins; a lower one is ignored.
- `notchy-<build>.zip` — the source for that build, verified against `sha256`.

The app downloads the source and builds it locally with `build.sh`, signed with
the Mac's own developer certificate. No binaries are distributed here.
