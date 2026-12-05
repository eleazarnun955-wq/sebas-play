import fs from "node:fs";
import assert from "node:assert/strict";

const path = "android/app/build.gradle";
if (!fs.existsSync(path)) throw new Error("No se encontró android/app/build.gradle después de cap sync.");
let gradle = fs.readFileSync(path, "utf8");
const set = (pattern, replacement, label) => {
  if (!pattern.test(gradle)) throw new Error("No se pudo actualizar " + label + " en build.gradle.");
  gradle = gradle.replace(pattern, replacement);
};
set(/versionCode\s+\d+/, "versionCode 30701", "versionCode");
set(/versionName\s+["'][^"']+["']/, 'versionName "30.7"', "versionName");
fs.writeFileSync(path, gradle);
assert.match(gradle, /versionCode\s+30701/);
assert.match(gradle, /versionName\s+"30\.7"/);
console.log("Android versionCode 30701 / versionName 30.7 configured.");
