const API_BASE = "https://api.netatmo.com";
const TIMEOUT_MS = 30_000;

/** Maximum number of measurements getmeasure returns per request. */
export const MAX_MEASUREMENTS = 1024;
/** Length of the buckets that scale=5min aggregates measurements into. */
export const INTERVAL_SECONDS = 5 * 60;

// The order must match the destructuring in parseMeasurements.
const TYPES = ["temperature", "co2", "humidity", "pressure", "noise"];

export type Measurement = {
  /** Unix time in seconds */
  ts: number;
  temperature: number | null;
  co2: number | null;
  humidity: number | null;
  pressure: number | null;
  noise: number | null;
};

export type Tokens = { accessToken: string; refreshToken: string };

async function request(label: string, url: string | URL, init: RequestInit): Promise<any> {
  const res = await fetch(url, { ...init, signal: AbortSignal.timeout(TIMEOUT_MS) });
  if (!res.ok) {
    throw new Error(`Netatmo ${label} failed: HTTP ${res.status} ${await res.text()}`);
  }
  return res.json();
}

export async function refreshTokens(params: {
  clientId: string;
  clientSecret: string;
  refreshToken: string;
}): Promise<Tokens> {
  const json = await request("token refresh", `${API_BASE}/oauth2/token`, {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "refresh_token",
      client_id: params.clientId,
      client_secret: params.clientSecret,
      refresh_token: params.refreshToken,
    }),
  });
  if (!json.access_token || !json.refresh_token) {
    throw new Error("Netatmo token refresh returned no tokens");
  }
  return { accessToken: json.access_token, refreshToken: json.refresh_token };
}

export async function getMeasurements(params: {
  accessToken: string;
  deviceId: string;
  dateBegin: number;
}): Promise<Measurement[]> {
  const url = new URL(`${API_BASE}/api/getmeasure`);
  url.search = new URLSearchParams({
    device_id: params.deviceId,
    scale: "5min",
    type: TYPES.join(","),
    date_begin: String(params.dateBegin),
    limit: String(MAX_MEASUREMENTS),
    optimize: "false",
  }).toString();
  const json = await request("getmeasure", url, {
    headers: { Authorization: `Bearer ${params.accessToken}` },
  });
  return parseMeasurements(json.body);
}

/** Parses a getmeasure body requested with optimize=false: { "<unix time>": [values] } */
export function parseMeasurements(body: unknown): Measurement[] {
  if (typeof body !== "object" || body === null) {
    throw new Error("Netatmo getmeasure returned an unexpected body");
  }
  return Object.entries(body).map(([key, values]) => {
    const ts = Number(key);
    if (!Array.isArray(values) || values.length !== TYPES.length || !(ts > 1e9)) {
      throw new Error("Netatmo getmeasure returned an unexpected body");
    }
    const [temperature, co2, humidity, pressure, noise] = values;
    return { ts, temperature, co2, humidity, pressure, noise };
  });
}

/**
 * Decides where to start fetching: right after the latest stored row, so a run also
 * catches up on earlier failed runs. While the table is empty, starts from the latest
 * window that fits in one request.
 *
 * With scale=5min, ts is a multiple of 5 minutes. Adding half an interval skips the stored row.
 */
export function decideDateBegin(latestTs: number | null, now: number): number {
  return latestTs !== null
    ? latestTs + INTERVAL_SECONDS / 2
    : now - MAX_MEASUREMENTS * INTERVAL_SECONDS;
}
