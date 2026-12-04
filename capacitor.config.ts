import type { CapacitorConfig } from "@capacitor/cli";

const config: CapacitorConfig = {
  // SEBAS PLAY 30.4: separate installation; V30.3 and earlier remain untouched.
  appId: "com.eleazarcompany.sebasplay.v304.jellyfin20261203",
  appName: "SEBAS PLAY 30.4",
  webDir: "dist",
  bundledWebRuntime: false,
  android: { allowMixedContent: true }
};

export default config;
