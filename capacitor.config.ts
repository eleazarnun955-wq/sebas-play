import type { CapacitorConfig } from "@capacitor/cli";

const config: CapacitorConfig = {
  // SEBAS PLAY 30.7: separate installation; V30.3 and earlier remain untouched.
  appId: "com.eleazarcompany.sebasplay.v307.rokustability20261204",
  appName: "SEBAS PLAY 30.7",
  webDir: "dist",
  bundledWebRuntime: false,
  android: { allowMixedContent: true }
};

export default config;
