# SEBAS PLAY — Jellyfin compatibility bridge (engineering track for 30.5)

## Confirmed requirements
- JellyRock Roku client: Roku OS 15.1 or later and Jellyfin Server 10.7.0 or later.
- JellyRock Companion plugin: Jellyfin Server 10.11 or later for its server-assisted features.
- The user's Roku OS 15.3 passes the Roku-side minimum.

## Laptop safety decision
The user's current media host is Windows 10 32-bit on an older Pentium laptop with 4 GB RAM. Do not ask the user to replace or upgrade that server during the V30.4 test. Jellyfin's current standard Windows path is not a safe assumption for a 32-bit installation, and the laptop's actual CPU instruction support and available RAM must be checked before any self-built x86 server is considered. Preserve the custom SEBAS PLAY server and its existing /health, /api/catalog, bearer-token and HTTP Range behavior.

## Compatibility bridge
The Android Jellyfin adapter now exposes a server-version assessment:
- Jellyfin 10.7.0+ is the minimum for JellyRock interoperability.
- Jellyfin 10.11.0+ meets the minimum for JellyRock Companion.
- A missing or malformed version is reported as unknown and must not be treated as compatible.

This gate is informational only. It does not install a server, alter the laptop, or imply that the custom SEBAS server speaks the Jellyfin API.

## Roku strategy
Keep the current SEBAS PLAY Roku package as the fallback and do not assume that ECP alone provides Jellyfin casting. Test JellyRock as a separate client against a real Jellyfin server first; only then decide whether to implement Companion-compatible casting or another documented handoff. Retain GPL-2.0 notices for any adapted JellyRock source and keep SEBAS PLAY branding distinct.

## Acceptance checklist before a future APK
- V30.4 physical test confirms MI LAPTOP remains visible and connects exactly as before.
- Jellyfin endpoint test succeeds against a real server version.
- Roku 15.3 playback tested with a compatible Jellyfin server.
- Android package ID, version code and visible app name are unique from all earlier installs.
- Previous APKs and the existing Windows server remain untouched.
