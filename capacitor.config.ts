import type { CapacitorConfig } from "@capacitor/cli";

const config: CapacitorConfig = {
  // SEBAS PLAY 30.0: independent package for physical testing; older installs remain untouched.
  appId: "com.eleazarcompany.sebasplay.v30.directoroku20261201",
  appName: "SEBAS PLAY 30.0",
  webDir: "dist",
  bundledWebRuntime: false,
  android: { allowMixedContent: true }
};

export default config;
