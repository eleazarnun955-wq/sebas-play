import assert from "node:assert/strict";
import fs from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { spawn } from "node:child_process";

const temp = await fs.mkdtemp(path.join(os.tmpdir(), "sebas-play-media-"));
const sample = Buffer.from("SEBAS-PLAY-TEST");
await fs.writeFile(path.join(temp, "sample.mp4"), sample);
await fs.writeFile(path.join(temp, "sample.mkv"), Buffer.from("MKV-TEST"));
await fs.writeFile(path.join(temp, "sample.avi"), Buffer.from("AVI-TEST"));
for (let i = 0; i < 40; i++) await fs.writeFile(path.join(temp, `bulk-${String(i).padStart(3, "0")}.mp4`), Buffer.from("BULK-TEST"));
await fs.writeFile(path.join(temp, "The Office S02E03 - Office Olympics.mp4"), Buffer.from("EPISODE-TEST"));
await fs.writeFile(path.join(temp, "The Office 1x02 - Diversity Day.mp4"), Buffer.from("EPISODE-TEST-2"));
await fs.mkdir(path.join(temp, "The Bear", "Season 01"), { recursive: true });
await fs.writeFile(path.join(temp, "The Bear", "Season 01", "Episode 04 - Pasta.mp4"), Buffer.from("FOLDER-EPISODE-TEST"));
await fs.mkdir(path.join(temp, "Subcarpeta"), { recursive: true });
await fs.writeFile(path.join(temp, "Subcarpeta", "episode.webm"), Buffer.from("WEBM-TEST"));
const env = {
  ...process.env,
  SEBAS_MEDIA_ROOT: temp,
  SEBAS_HOST: "127.0.0.1",
  SEBAS_PORT: "18787",
  SEBAS_ACCESS_TOKEN: "test-access-token-that-is-long-enough-123456",
  SEBAS_SIGNING_SECRET: "test-signing-secret-that-is-long-enough-for-hmac-123456789",
  SEBAS_PUBLIC_BASE_URL: "http://127.0.0.1:18787",
};
const child = spawn(process.execPath, [new URL("./server.mjs", import.meta.url).pathname], { env, stdio: ["ignore", "pipe", "pipe"] });
let logs = "";
child.stdout.on("data", chunk => { logs += chunk.toString(); });
child.stderr.on("data", chunk => { logs += chunk.toString(); });
const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
try {
  let health;
  for (let i = 0; i < 30; i++) {
    try { health = await fetch("http://127.0.0.1:18787/health"); if (health.ok) break; }
    catch {}
    if (child.exitCode !== null) throw new Error("Media server exited: " + logs);
    await wait(250);
  }
  assert.ok(health?.ok, "health endpoint did not become ready: " + logs);
  const healthData = await health.json();
  assert.equal(healthData.ok, true);
  assert.equal(healthData.version, "13.1");
  assert.equal("storage_root" in healthData, false, "public health must not expose the laptop's local media path");
  assert.equal("port" in healthData, false, "public health must not expose internal server configuration");
  assert.equal(health.headers.get("access-control-allow-origin"), "*");

  const deniedCapabilities = await fetch("http://127.0.0.1:18787/api/capabilities");
  assert.equal(deniedCapabilities.status, 401, "capabilities must require admin token");

  const queryTokenCapabilities = await fetch("http://127.0.0.1:18787/api/capabilities?access_token=" + encodeURIComponent(env.SEBAS_ACCESS_TOKEN));
  assert.equal(queryTokenCapabilities.status, 401, "admin credentials in query strings must be rejected to prevent URL/log leakage");
  const capabilitiesResponse = await fetch("http://127.0.0.1:18787/api/capabilities", { headers: { authorization: "Bearer " + env.SEBAS_ACCESS_TOKEN } });
  assert.equal(capabilitiesResponse.status, 200, "authorized clients must be able to inspect server capabilities");
  const capabilities = await capabilitiesResponse.json();
  assert.equal(capabilities.automaticLibraryScan, true);
  assert.equal(capabilities.rangePlayback, true);
  assert.equal(typeof capabilities.ffmpeg.installed, "boolean");
  assert.equal(capabilities.ffmpeg.transcodingEndpoint, capabilities.ffmpeg.installed, "the signed Roku conversion endpoint must be enabled exactly when FFmpeg is detected");

  const unsignedTranscode = await fetch("http://127.0.0.1:18787/transcode/sample.mkv");
  assert.equal(unsignedTranscode.status, 401, "transcoding must reject unsigned requests before exposing FFmpeg status or capacity");

  const landing = await fetch("http://127.0.0.1:18787/");
  assert.equal(landing.status, 200, "server home page must load");
  const landingHtml = await landing.text();
  assert.match(landingHtml, /SEBAS PLAY/);
  const pairCode = landingHtml.match(/letter-spacing:10px[^>]*>(\\d{6})<\\/div>/)?.[1];
  assert.ok(pairCode, "server home page must display a six-digit one-time Roku pairing code");
  const badPair = await fetch("http://127.0.0.1:18787/api/roku/pair", { method:"POST", headers:{"content-type":"application/json"}, body:JSON.stringify({code:"000000"}) });
  assert.equal(badPair.status, 401, "invalid Roku pairing codes must be rejected");
  const pairResponse = await fetch("http://127.0.0.1:18787/api/roku/pair", { method:"POST", headers:{"content-type":"application/json"}, body:JSON.stringify({code:pairCode}) });
  assert.equal(pairResponse.status, 200, "a valid local one-time Roku code must pair");
  const pairData = await pairResponse.json();
  assert.equal(pairData.ok, true);
  assert.equal(pairData.access, "catalog-read-only");
  assert.equal(typeof pairData.token, "string");
  assert.ok(pairData.token.length >= 64);
  const reusedPair = await fetch("http://127.0.0.1:18787/api/roku/pair", { method:"POST", headers:{"content-type":"application/json"}, body:JSON.stringify({code:pairCode}) });
  assert.equal(reusedPair.status, 401, "Roku pairing codes must be single-use");
  const rokuUpload = await fetch("http://127.0.0.1:18787/api/upload?name=roku-denied.mp4", { method:"POST", headers:{authorization:"Bearer "+pairData.token,"content-type":"video/mp4"}, body:Buffer.from("NO") });
  assert.equal(rokuUpload.status, 401, "the Roku token must not authorize uploads");

  const upload = await fetch("http://127.0.0.1:18787/api/upload?name=uploaded.mp4", {
    method: "POST",
    headers: { authorization: "Bearer " + env.SEBAS_ACCESS_TOKEN, "content-type": "video/mp4" },
    body: Buffer.from("NEW-VIDEO"),
  });
  assert.equal(upload.status, 201, "authenticated uploads must be accepted");
  const uploaded = await upload.json();
  assert.match(uploaded.file, /uploaded\.mp4$/);
  const denied = await fetch("http://127.0.0.1:18787/api/catalog");
  assert.equal(denied.status, 401, "catalog must require admin token");
  const rokuCatalog = await fetch("http://127.0.0.1:18787/api/catalog", {headers:{authorization:"Bearer "+pairData.token}});
  assert.equal(rokuCatalog.status, 200, "paired Roku read-only token must retrieve the catalog");
  const deniedUpload = await fetch("http://127.0.0.1:18787/api/upload?name=denied.mp4", {
    method: "POST",
    headers: { "content-type": "video/mp4" },
    body: Buffer.from("NO"),
  });
  assert.equal(deniedUpload.status, 401, "uploads must require admin token");
  const unsupportedUpload = await fetch("http://127.0.0.1:18787/api/upload?name=notes.txt", {
    method: "POST",
    headers: { authorization: "Bearer " + env.SEBAS_ACCESS_TOKEN, "content-type": "text/plain" },
    body: Buffer.from("NO"),
  });
  assert.equal(unsupportedUpload.status, 415, "uploads must reject unsupported file types");

  const catalogResponse = await fetch("http://127.0.0.1:18787/api/catalog", {
    headers: { authorization: "Bearer " + env.SEBAS_ACCESS_TOKEN }
  });
  assert.equal(catalogResponse.status, 200);
  const catalog = await catalogResponse.json();
  assert.equal(catalog.count, 48, "catalog must include MP4, MKV, AVI, recursively found WebM, three episodes, uploaded MP4 and 40 bulk-scanned files");
  assert.equal(catalog.items.filter(item => item.file.startsWith("bulk-") && item.mime_type === "video/mp4").length, 40, "bounded parallel scanning must include every file in a large folder");
  assert.equal(catalog.counts.episodes, 3, "automatic scan must identify filename patterns and episode numbers inside season folders");
  assert.equal(catalog.counts.series, 2, "episodes must be grouped into series using filename or parent folders");
  assert.equal(catalog.counts.seasons, 3, "episodes must be grouped into seasons, including Season folders");
  const office = catalog.series.find(show => show.title === "The Office");
  const bear = catalog.series.find(show => show.title === "The Bear");
  assert.ok(office && bear, "series names must be inferred from parent folders when filenames only contain episode numbers");
  assert.equal(office.seasons[0].season_number, 1);
  assert.equal(office.seasons[0].episodes[0].episode_number, 2);
  assert.equal(bear.seasons[0].season_number, 1);
  assert.equal(bear.seasons[0].episodes[0].episode_number, 4);
  const groupedEpisode = office.seasons[1].episodes[0];
  if (capabilities.ffmpeg.installed) assert.ok((groupedEpisode.transcode_url || "").includes("/transcode/"), "grouped Roku episodes must expose signed FFmpeg URLs");
  else assert.equal(groupedEpisode.transcode_url, null, "grouped episodes must not expose conversion URLs when FFmpeg is unavailable");
  const mkvItem = catalog.items.find(item => item.file === "sample.mkv");
  assert.ok(mkvItem, "catalog must expose the MKV sample");
  if (capabilities.ffmpeg.installed) {
    assert.ok((mkvItem.transcode_url || "").includes("/transcode/"), "non-MP4 files must expose a signed Roku conversion URL when FFmpeg is installed");
  } else {
    assert.equal(mkvItem.transcode_url, null, "do not expose a conversion URL when FFmpeg is unavailable");
  }
  assert.equal(office.seasons[1].season_number, 2);
  assert.equal(office.seasons[1].episodes[0].episode_number, 3);
  assert.ok(catalog.items.some(item => item.media_type === "episode" && item.series_title === "The Office" && item.season_number === 2 && item.episode_number === 3));
  assert.ok(catalog.items.some(item => item.media_type === "episode" && item.series_title === "The Bear" && item.season_number === 1 && item.episode_number === 4));
  assert.ok(catalog.items.some(item => item.media_type === "movie" && item.year === null));
  assert.ok(catalog.items.some(item => item.file === "sample.mkv" && item.mime_type === "video/x-matroska"));
  assert.ok(catalog.items.some(item => item.file === "sample.avi" && item.mime_type === "video/x-msvideo"));
  assert.ok(catalog.items.some(item => item.file === path.join("Subcarpeta", "episode.webm").split(path.sep).join("/")));
  const sampleItem = catalog.items.find(item => item.file === "sample.mp4");
  assert.ok(sampleItem, "original test video should remain in the library");
  const aviItem = catalog.items.find(item => item.file === "sample.avi");
  assert.ok(mkvItem && aviItem, "MKV and AVI must be listed alongside MP4");
  const stream = await fetch(sampleItem.stream_url, { headers: { range: "bytes=0-5" } });
  assert.equal(stream.status, 206, "video endpoint must support HTTP Range");
  assert.equal(stream.headers.get("content-range"), `bytes 0-5/${sample.length}`);
  assert.equal(await stream.text(), "SEBAS-");
  const suffixStream = await fetch(sampleItem.stream_url, { headers: { range: "bytes=-4" } });
  assert.equal(suffixStream.status, 206, "video endpoint must support suffix byte ranges");
  assert.equal(suffixStream.headers.get("content-range"), `bytes ${sample.length - 4}-${sample.length - 1}/${sample.length}`);
  assert.equal(await suffixStream.text(), "TEST");
  const headStream = await fetch(sampleItem.stream_url, { method: "HEAD" });
  assert.equal(headStream.status, 200, "video endpoint must support HEAD requests");
  assert.equal(headStream.headers.get("content-length"), String(sample.length));
  assert.equal(await headStream.text(), "", "HEAD responses must not include a body");
  const invalidRange = await fetch(sampleItem.stream_url, { headers: { range: "bytes=9999-" } });
  assert.equal(invalidRange.status, 416, "out-of-range requests must be rejected");
  // LAN requests must create URLs pointing to the laptop, never localhost.
  const lanResponse = await fetch("http://127.0.0.1:18787/api/catalog", {
    headers: { authorization: "Bearer " + env.SEBAS_ACCESS_TOKEN, "x-forwarded-host": "192.168.1.15:18787", "x-forwarded-proto": "http" }
  });
  assert.equal(lanResponse.status, 200);
  const lanCatalog = await lanResponse.json();
  assert.ok(lanCatalog.items[0].stream_url.startsWith("http://192.168.1.15:18787/media/"));
  assert.ok(!lanCatalog.items[0].stream_url.includes("localhost"));

  // A reverse proxy can supply the stable public HTTPS hostname.
  const remoteResponse = await fetch("http://127.0.0.1:18787/api/catalog", {
    headers: {
      authorization: "Bearer " + env.SEBAS_ACCESS_TOKEN,
      host: "127.0.0.1:18787",
      "x-forwarded-host": "media.example.test",
      "x-forwarded-proto": "https"
    }
  });
  assert.equal(remoteResponse.status, 200);
  const remoteCatalog = await remoteResponse.json();
  assert.ok(remoteCatalog.items[0].stream_url.startsWith("https://media.example.test/media/"));

  console.log("PASS: recursive catalog includes MP4/MKV/AVI/WebM, plus protected access, LAN/HTTPS URLs, signed playback and HTTP Range.");
} finally {
  child.kill("SIGTERM");
  await wait(150);
  await fs.rm(temp, { recursive: true, force: true });
}
