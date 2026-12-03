import type { CapacitorConfig } from "@capacitor/cli";

const config: CapacitorConfig = {
  // SEBAS PLAY 30.3: independent package for physical testing; older installs remain untouched.
  appId: "com.eleazarcompany.sebasplay.v30.cast20261203",
  appName: "SEBAS PLAY 30.3",
  webDir: "dist",
  bundledWebRuntime: false,
  android: { allowMixedContent: true }
};

export default config;
