import type { CapacitorConfig } from "@capacitor/cli";

const config: CapacitorConfig = {
  // New collision-avoidance ID, distinct from all earlier SEBAS PLAY package IDs.
  appId: "com.eleazarcompany.sebasplay.v30.rokuplaybackfix20261202",
  appName: "SEBAS PLAY v30",
  webDir: "dist",
  bundledWebRuntime: false,
  android: {
    allowMixedContent: true
  }
};

export default config;
