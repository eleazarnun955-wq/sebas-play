import assert from "node:assert/strict";
import fs from "node:fs";

const read = path => fs.readFileSync(new URL("../" + path, import.meta.url), "utf8");
const home = read("apps/roku/components/HomeScene.brs");
const rokuDirectConnect = read("src/RokuDirectConnect.tsx");
const homeXml = read("apps/roku/components/HomeScene.xml");
const catalog = read("apps/roku/components/CatalogTask.brs");
const catalogXml = read("apps/roku/components/CatalogTask.xml");
const player = read("apps/roku/components/PlayerScene.brs");
const playerXml = read("apps/roku/components/PlayerScene.xml");

const main = read("apps/roku/source/main.brs");
const manifest = read("apps/roku/manifest");
assert.match(manifest, /^title=SEBAS PLAY 30\.10$/m, "Roku package must identify itself as V30.10");
assert.match(manifest, /^minor_version=10$/m, "Roku channel version must be 30.10");
assert.match(home, /CreateObject\("roRegistrySection", "SEBASPLAY308"\)/, "Roku V30.10 must use an isolated registry section");
assert.match(home, /previousRegistry = CreateObject\("roRegistrySection", "SEBASPLAY307"\)/, "Roku V30.10 must migrate the saved V30.7 laptop pairing");
assert.match(player, /CreateObject\("roRegistrySection", "SEBASPLAY308"\)/, "Roku V30.10 playback state must be isolated");

assert.doesNotMatch(homeXml, /brandIntroOverlay|brandIntroAudio|brandIntroTimer/, "Roku home must not contain a full-screen splash that can block the menu");
assert.doesNotMatch(home, /onBrandIntroFinished|pkg:\/audio\/sebas-play-intro\.mp3/, "Roku menu startup must not depend on splash audio or timer callbacks");
assert.match(home, /m\.connectButton\.text = "Conectar laptop \(IP y token\)"/, "Roku must offer direct laptop pairing from the TV remote");
assert.match(home, /m\.top\.launchLaptopUrl/, "Roku scene must receive the laptop address from Android");
assert.match(home, /m\.top\.launchLaptopToken/, "Roku scene must receive the laptop token from Android");
assert.match(home, /ObserveField\("launchLaptopUrl", "onLaunchLaptopConnectionChanged"\)[\s\S]*ObserveField\("launchLaptopToken", "onLaunchLaptopConnectionChanged"\)/, "Roku must observe Android launch arguments even when they arrive after SceneGraph init");
assert.match(home, /sub onLaunchLaptopConnectionChanged\(\)[\s\S]*loadCatalog\(\)/, "Receiving Android laptop settings must persist them and refresh the Roku library");
assert.match(home, /m\.registry\.Write\("laptopUrl", m\.laptopUrl\)[\s\S]*m\.registry\.Write\("laptopToken", m\.laptopToken\)/, "Roku must persist the laptop connection received from Android");
assert.match(main, /args\.DoesExist\("laptopUrl"\)[\s\S]*args\.DoesExist\("laptopToken"\)/, "Roku launch handler must pass Android laptop settings to HomeScene");
assert.match(home, /else if index = 1\s+loadCatalog\(\)/, "Actualizar biblioteca must reload the laptop library");
assert.match(rokuDirectConnect, /"\/api\/capabilities"[\s\S]*capabilities\?\.ffmpeg\?\.installed===true/, "Android must detect FFmpeg from the authenticated capabilities endpoint before using adaptive Roku playback");
assert.match(rokuDirectConnect, /headers:\{Authorization:"Bearer "\+laptopToken\}/, "Android must authenticate the FFmpeg capability check with the saved laptop token");
const mediaServer = read("server/windows-media/server.mjs");
assert.match(mediaServer, /url\.pathname === "\/api\/capabilities"[\s\S]*ffmpeg:getFfmpegStatus\(\)/, "Windows media server must expose FFmpeg availability through /api/capabilities");
assert.match(mediaServer, /"scale=1280:720:force_original_aspect_ratio=decrease:force_divisible_by=2"/, "FFmpeg must scale to a Roku-safe maximum frame without malformed expression escaping");
assert.match(mediaServer, /"-c:v","libx264"[\s\S]*"-profile:v","baseline"[\s\S]*"-pix_fmt","yuv420p"[\s\S]*"-c:a","aac"/, "Roku conversion must produce H.264 baseline, yuv420p video and AAC audio");
assert.doesNotMatch(rokuDirectConnect, /health\?\.ffmpeg/, "Android must not expect FFmpeg status in the basic health response");
assert.match(rokuDirectConnect, /mediaUrl\.replace\("\/media\/",\s*"\/roku\/"\)/, "Laptop casts must use the adaptive Roku playback endpoint when supported");
assert.match(catalog, /if transcodeUrl <> "" then playUrl = transcodeUrl/, "MP4 movies must use the normalized stream when available");
assert.match(catalog, /if episodeTranscodeUrl <> "" then episodeUrl = episodeTranscodeUrl/, "MP4 episodes must use the normalized stream when available");
assert.match(home, /sub askLaptopAddress\(\)[\s\S]*StandardKeyboardDialog[\s\S]*sub onLaptopAddressEntered\(\)/, "Roku must let the user enter the laptop IP directly on the TV");
assert.match(home, /sub askLaptopToken\(\)[\s\S]*StandardKeyboardDialog[\s\S]*sub onLaptopTokenEntered\(\)/, "Roku must let the user enter the laptop access token directly on the TV");
assert.match(home, /m\.registry\.Write\("laptopUrl", m\.laptopUrl\)[\s\S]*m\.registry\.Write\("laptopToken", m\.laptopToken\)/, "Direct Roku pairing must persist both laptop address and token");
assert.match(home, /if Len\(token\) < 24/, "Direct Roku pairing must reject obviously incomplete access tokens");
assert.match(home, /value = "http:\/\/" \+ value/, "Roku pairing must normalize an IP address without a scheme");

assert.match(home, /m\.task\.localOnly = m\.directLaptopOnly/, "Manual Roku pairing must select laptop-only mode");
assert.match(catalogXml, /field id="localOnly" type="boolean"/, "CatalogTask must expose laptop-only mode");
assert.ok(catalog.indexOf("if m.top.localOnly") >= 0 && catalog.indexOf("if m.top.localOnly") < catalog.indexOf("supabaseUrl = SebasPlaySupabaseUrl()"), "Direct Roku pairing must bypass Supabase before contacting the laptop");
assert.match(home, /taskState = LCase\(safeString\(m\.task\.state\)\)/, "Roku task recovery must use lowercase Task states");
assert.match(homeXml, /laptopTokenDialogTimer/, "Roku must defer the second keyboard dialog to avoid overlapping dialog transitions");
assert.match(catalogXml, /extends="Task"/, "Catalog network work must run in a SceneGraph Task");
assert.match(catalog, /SetUrl\(baseUrl \+ "\/health"\)/, "Laptop connection must validate server health first");
assert.match(catalog, /SetUrl\(baseUrl \+ "\/api\/catalog"\)[\s\S]*AddHeader\("Authorization", "Bearer " \+ token\)/, "Catalog token must be sent only in the Authorization header");
assert.doesNotMatch(catalog, /api\/catalog\?token=/i, "Catalog token must never be placed in the URL");
assert.match(playerXml, /<Video id="video"/, "Native Roku video player must exist");
assert.match(player, /ObserveField\("state", "onVideoState"\)/, "Player must observe playback state");
assert.match(player, /state = "error"[\s\S]*state = "finished"/, "Player must handle errors and normal completion");
console.log("PASS: v30.10 direct Roku-to-laptop IP/token pairing, Android handoff and library refresh.");

const syncTask = read("apps/roku/components/SyncTask.brs");
const syncTaskXml = read("apps/roku/components/SyncTask.xml");
assert.match(syncTaskXml, /extends="Task"/, "Account sync and pairing must run in a SceneGraph Task");
assert.match(syncTask, /AsyncGetToString\(\)/, "SyncTask must use asynchronous GET requests");
assert.match(syncTask, /AsyncPostFromString\(body\)/, "SyncTask must use asynchronous POST requests");
assert.match(syncTask, /Wait\(timeoutMs, port\)/, "SyncTask must cap network waits");
assert.match(syncTask, /AsyncCancel\(\)/, "SyncTask must cancel requests that exceed the timeout");
assert.match(home, /startSyncTask\("pair-device"/, "Pairing must use the background sync task");
assert.match(home, /startSyncTask\("favorite"/, "Favorite writes must use the background sync task");
assert.match(home, /startSyncTask\("sync"/, "Account refresh must use the background sync task");
console.log("PASS: Roku account pairing, favorites and sync run off the UI thread.");

const progressTask = read("apps/roku/components/ProgressTask.brs");
const progressTaskXml = read("apps/roku/components/ProgressTask.xml");
assert.match(progressTaskXml, /extends="Task"/, "Playback progress network writes must run in a SceneGraph Task");
assert.match(player, /CreateObject\("roSGNode", "ProgressTask"\)/, "Player must delegate cloud progress writes to ProgressTask");
assert.doesNotMatch(player, /syncTransfer\.PostFromString/, "Player UI thread must not perform blocking cloud progress writes");
assert.match(progressTask, /AsyncPostFromString\(FormatJson\(payload\)\)/, "ProgressTask must persist playback position asynchronously");
assert.match(progressTask, /Wait\(8000, port\)/, "ProgressTask must cap progress upload waits");
console.log("PASS: playback progress uploads run off the Roku UI thread.");

for (const [name, source] of [["CatalogTask", catalog], ["SyncTask", syncTask], ["ProgressTask", progressTask]]) {
  const transfers = (source.match(/CreateObject\("roUrlTransfer"\)/g) || []).length;
  const guarded = (source.match(/\b\w+\.SetMinimumTransferRate\(/g) || []).length;
  assert.equal(guarded, transfers, name + " must protect every network transfer against stalled responses");
}
console.log("PASS: Roku catalog, account sync and playback progress transfers have stall protection.");

const syncFunction = read("supabase/functions/roku-device-sync/index.ts");
assert.match(syncFunction, /access-control-allow-headers":"authorization, x-client-info, apikey, content-type, x-retry-count, traceparent, tracestate, baggage"/, "Supabase function CORS must allow the headers sent by supabase-js browser clients");
assert.ok(home.includes('m.actions.ObserveField("buttonSelected", "onActionSelected")'), "Roku action buttons must be wired to their handler");
console.log("PASS: Android pairing CORS headers, direct laptop handoff and Roku library refresh regression checks.");

assert.ok(catalog.includes('if laptopUrl <> "" and laptopToken <> ""') && catalog.includes('loadLaptopCatalog(root, laptopUrl, laptopToken)'), "Roku must add the private laptop library when Android passes its saved connection");
assert.match(catalog, /loadCollection\(root, supabaseUrl, publicKey, "movies"/, "Roku must show the published SEBAS PLAY movie catalog");
assert.match(catalog, /loadSeriesEpisodes\(root, supabaseUrl, publicKey\)/, "Roku must show published series episodes");
assert.ok(catalog.indexOf('loadCollection(root, supabaseUrl, publicKey, "live_channels"') < catalog.indexOf("m.top.catalog = root") && catalog.indexOf("m.top.catalog = root") < catalog.indexOf("loadSeriesEpisodes(root, supabaseUrl, publicKey)"), "Roku must publish the first usable catalog before slower series requests");
assert.ok(home.includes("if catalog.GetChildCount() > 0 then m.rows.SetFocus(true)"), "Roku must move focus to the catalog as soon as the first rows arrive");
assert.match(catalog, /loadCollection\(root, supabaseUrl, publicKey, "live_channels"/, "Roku must show published live channels");
assert.match(catalog, /is_published=eq\.true/, "Roku catalog queries must exclude unpublished content");
assert.match(catalog, /release_year=gte\.2023/, "Roku must exclude older movies and series");
assert.match(catalog, /playableEntry = isDirectPlayableUrl\(entryUrl\)[\s\S]*if tableName = "live_channels" then playableEntry = isDirectLiveStreamUrl\(entryUrl\)/, "Roku live TV must require a direct HLS manifest");
assert.match(catalog, /function isDirectLiveStreamUrl[\s\S]*Right\(url, 5\) = "\.m3u8"/, "Roku live TV must reject web pages and non-HLS URLs");
assert.match(catalog, /item\.StreamFormat = "hls"/, "Roku must play direct live channels as HLS");
assert.match(catalog, /isDirectPlayableUrl\(safeString\(episode\.video_url\)\)/, "Roku episodes must require direct media URLs");
assert.match(catalog, /if tableName = "live_channels" then playableEntry = isDirectLiveStreamUrl\(entryUrl\)/, "Roku live TV must use strict HLS-only validation");
assert.match(catalog, /item\.StreamFormat = "hls"/, "Roku live TV must use the HLS player mode");
assert.match(catalog, /item\.Url = safeString\(entry\.video_url\)/, "Movies must use their direct video URL field");
assert.match(catalog, /item\.Url = safeString\(entry\.stream_url\)/, "Live channels must use their direct stream URL field");
assert.match(home, /if m\.catalogLoading[\s\S]*return[\s\S]*m\.catalogLoading = true/, "Roku must prevent overlapping catalog refresh tasks");
assert.match(home, /ObserveField\("finished", "onCatalogFinished"\)/, "Roku must unlock refresh only after the catalog task finishes");
assert.match(home, /m\.refreshButton\.enabled = false[\s\S]*m\.refreshButton\.enabled = true/, "Refresh button must be disabled only while its task is active");
assert.match(catalogXml, /field id="finished" type="boolean"/, "CatalogTask must expose a completion flag");
assert.match(catalog, /series_id=in\.\([\s\S]*season_id=in\.\(/, "Series, seasons and episodes must load in bounded batch requests");
assert.match(catalog, /getTransferResponse\(healthRequest, 6000\)/, "Laptop health probe must have a short timeout");
assert.match(catalog, /getTransferResponse\(request, 15000\)/, "Laptop catalog fetch must have a bounded timeout");
console.log("PASS: Roku combines published SEBAS PLAY discovery catalog with the optional private laptop library.");
