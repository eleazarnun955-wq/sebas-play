export type JellyfinPublicInfo = { ServerName?: string; Version?: string; Id?: string };
export type JellyfinCompatibility = {
  version: string;
  supported: boolean;
  jellyRockMinimumMet: boolean;
  companionMinimumMet: boolean;
  message: string;
};
export type JellyfinUser = { Id: string; Name: string };
export type JellyfinAuthResult = { AccessToken: string; User: JellyfinUser; ServerId?: string };
export type JellyfinView = { Id: string; Name: string; CollectionType?: string; ImageTags?: Record<string,string> };
export type JellyfinItem = {
  Id: string; Name: string; Type: string; Overview?: string; ProductionYear?: number;
  RunTimeTicks?: number; ImageTags?: Record<string,string>; SeriesName?: string;
};
export type JellyfinItemsResult = { Items: JellyfinItem[]; TotalRecordCount: number; StartIndex: number };

const CLIENT = "SEBAS PLAY";
const DEVICE = "Android";
const VERSION = "30.4";

function compareVersion(actual: string, required: string): number {
  const a = actual.split(/[.+-]/).slice(0, 3).map(part => Number.parseInt(part, 10));
  const b = required.split(".").map(part => Number.parseInt(part, 10));
  if (a.length !== 3 || a.some(value => !Number.isFinite(value))) return -1;
  for (let i = 0; i < 3; i += 1) {
    const difference = (a[i] ?? 0) - (b[i] ?? 0);
    if (difference !== 0) return difference;
  }
  return 0;
}

export function assessJellyfinCompatibility(info: JellyfinPublicInfo): JellyfinCompatibility {
  const version = info.Version?.trim() ?? "";
  const valid = /^\d+\.\d+\.\d+/.test(version);
  const supported = valid && compareVersion(version, "10.7.0") >= 0;
  const companionMinimumMet = valid && compareVersion(version, "10.11.0") >= 0;
  return {
    version: version || "desconocida",
    supported,
    jellyRockMinimumMet: supported,
    companionMinimumMet,
    message: !valid
      ? "No se pudo identificar la versión del servidor Jellyfin."
      : !supported
        ? "Este servidor es anterior a Jellyfin 10.7. Actualízalo antes de conectar JellyRock."
        : companionMinimumMet
          ? "Servidor compatible con JellyRock y con el requisito mínimo del complemento Companion."
          : "Servidor compatible con JellyRock. Las funciones avanzadas de Companion requieren Jellyfin 10.11 o posterior."
  };
}

export class JellyfinClient {
  readonly baseUrl: string;
  private accessToken = "";
  private userId = "";

  constructor(serverUrl: string, private readonly deviceId = "sebas-play-android-v304") {
    const parsed = new URL(serverUrl.trim());
    if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
      throw new Error("El servidor Jellyfin debe usar HTTP o HTTPS.");
    }
    this.baseUrl = parsed.href.replace(/\/+$/, "");
  }

  get authenticated(): boolean { return Boolean(this.accessToken && this.userId); }
  get currentUserId(): string { return this.userId; }

  private headers(json = false): Headers {
    const headers = new Headers({ Accept: "application/json" });
    if (json) headers.set("Content-Type", "application/json");
    const auth = [
      'MediaBrowser Client="' + CLIENT + '"',
      'Device="' + DEVICE + '"',
      'DeviceId="' + this.deviceId + '"',
      'Version="' + VERSION + '"'
    ];
    if (this.accessToken) auth.push('Token="' + this.accessToken + '"');
    headers.set("Authorization", auth.join(", "));
    return headers;
  }

  private async request<T>(path: string, init: RequestInit = {}): Promise<T> {
    const response = await fetch(this.baseUrl + path, {
      ...init,
      headers: this.headers(Boolean(init.body)),
      credentials: "omit",
      cache: "no-store"
    });
    if (!response.ok) {
      const detail = await response.text().catch(() => "");
      throw new Error("Jellyfin respondió HTTP " + response.status + (detail ? ": " + detail.slice(0, 180) : ""));
    }
    return response.json() as Promise<T>;
  }

  async getPublicInfo(): Promise<JellyfinPublicInfo> {
    return this.request<JellyfinPublicInfo>("/System/Info/Public");
  }

  async authenticate(username: string, password: string): Promise<JellyfinAuthResult> {
    const result = await this.request<JellyfinAuthResult>("/Users/AuthenticateByName", {
      method: "POST",
      body: JSON.stringify({ Username: username.trim(), Pw: password })
    });
    if (!result.AccessToken || !result.User?.Id) throw new Error("Jellyfin no devolvió una sesión válida.");
    this.accessToken = result.AccessToken;
    this.userId = result.User.Id;
    return result;
  }

  async getViews(): Promise<JellyfinView[]> {
    if (!this.authenticated) throw new Error("Primero inicia sesión en Jellyfin.");
    const result = await this.request<{ Items?: JellyfinView[] }>("/Users/" + encodeURIComponent(this.userId) + "/Views");
    return result.Items ?? [];
  }

  async getItems(parentId?: string, startIndex = 0, limit = 100): Promise<JellyfinItemsResult> {
    if (!this.authenticated) throw new Error("Primero inicia sesión en Jellyfin.");
    const query = new URLSearchParams({
      Recursive: "true",
      IncludeItemTypes: "Movie,Series,Episode",
      Fields: "Overview,MediaSources,Genres,DateCreated",
      StartIndex: String(Math.max(0, startIndex)),
      Limit: String(Math.min(200, Math.max(1, limit)))
    });
    if (parentId) query.set("ParentId", parentId);
    return this.request<JellyfinItemsResult>("/Users/" + encodeURIComponent(this.userId) + "/Items?" + query.toString());
  }

  async getPlaybackInfo(itemId: string): Promise<Record<string, unknown>> {
    if (!this.authenticated) throw new Error("Primero inicia sesión en Jellyfin.");
    return this.request<Record<string, unknown>>("/Items/" + encodeURIComponent(itemId) + "/PlaybackInfo?UserId=" + encodeURIComponent(this.userId), {
      method: "POST",
      body: JSON.stringify({})
    });
  }

  signOut(): void {
    this.accessToken = "";
    this.userId = "";
  }
}
