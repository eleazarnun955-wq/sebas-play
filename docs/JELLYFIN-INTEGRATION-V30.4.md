# SEBAS PLAY 30.4 — Jellyfin integration

## Goal
Add Jellyfin as an optional media-server source without replacing the existing SEBAS PLAY catalog, Supabase account data, or Windows laptop server.

## Preserved behavior
- Keep `src/LaptopConnection.tsx` and the visible **Mi laptop** entry intact.
- Keep the existing SEBAS PLAY Windows server protocol (`/health`, `/api/catalog`, bearer token, HTTP Range playback).
- Keep Supabase as the existing catalog/account source.
- Build Android 30.4 with a unique application ID, version code, and version name.
- Keep Roku as a separate SceneGraph package.

## Jellyfin source
The Android client adapter in `src/lib/jellyfin-client.ts` supports:
- Public server validation.
- Username/password authentication through Jellyfin.
- Library/view listing.
- Movie, series, and episode listing.
- PlaybackInfo requests.

The access token remains in memory only; passwords and tokens are not written to localStorage/sessionStorage. PlaybackInfo is metadata for the selected server/device profile; it does not itself guarantee Direct Play.

## Roku and casting
JellyRock is a separate GPL-2.0 Roku client project. Its current README requires Roku OS 15.1+ and Jellyfin Server 10.7+. Its optional JellyRock Companion plugin requires Jellyfin Server 10.11+ for casting while the Roku app is closed and some remote-control/SyncPlay features. The integration must use the documented Jellyfin/JellyRock APIs or companion plugin; do not assume that Roku ECP launch arguments alone can cast a Jellyfin session.

JellyRock source code may be adapted under GPL-2.0, but its name, logo, screenshots, and other branding are not granted by that code license. SEBAS PLAY must use its own artwork and retain applicable copyright/license notices for reused source.

## Server compatibility and rollout
Do not replace the existing Windows media server or ask the user to install Jellyfin on the laptop until OS architecture and available resources are verified. Preserve the current server as the working fallback. First validate the adapter against a test Jellyfin server, then integrate UI and Roku casting in separate tested steps.

## Legal media
Only add personal media, public-domain media, or streams the user is authorized to access and distribute. Catalog metadata and posters do not grant streaming rights.
