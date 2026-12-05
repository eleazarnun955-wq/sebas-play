import type { CapacitorConfig } from "@capacitor/cli";

const config: CapacitorConfig = {
  // SEBAS PLAY 30.9: separate installation; V30.3 and earlier remain untouched.
  appId: "com.eleazarcompany.sebasplay.v309.rokupairing20261205",
  appName: "SEBAS PLAY 30.9",
  webDir: "dist",
  bundledWebRuntime: false,
  android: { allowMixedContent: true }
};

export default config;
