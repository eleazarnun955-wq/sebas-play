import assert from "node:assert/strict";
import fs from "node:fs";

const source = fs.readFileSync("src/lib/jellyfin-client.ts", "utf8");
assert.match(source, /\/System\/Info\/Public/, "Must validate a Jellyfin server");
assert.match(source, /\/Users\/AuthenticateByName/, "Must authenticate with a Jellyfin user");
assert.match(source, /\/Users\/.*\/Views/, "Must load Jellyfin libraries");
assert.match(source, /\/Items\?/, "Must load catalog items");
assert.match(source, /\/PlaybackInfo/, "Must request server playback information");
assert.match(source, /credentials: "omit"/, "Must not rely on cross-site cookies");
assert.doesNotMatch(source, /localStorage|sessionStorage/, "Must not persist Jellyfin credentials in browser storage");
assert.match(source, /signOut\(\)/, "Must support clearing the in-memory session");
console.log("PASS: SEBAS PLAY 30.4 Jellyfin API client security and endpoint checks.");
