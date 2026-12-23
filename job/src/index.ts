import { MeasurementTable } from "./bigquery.ts";
import { decideDateBegin, getMeasurements, refreshTokens } from "./netatmo.ts";
import { addSecretVersion, destroyOldVersions, readSecret } from "./secrets.ts";

function env(name: string): string {
  const value = process.env[name];
  if (!value) throw new Error(`Environment variable ${name} is not set`);
  return value;
}

const iso = (seconds: number) => new Date(seconds * 1000).toISOString();

async function main() {
  const clientId = env("NETATMO_CLIENT_ID");
  const deviceId = env("NETATMO_DEVICE_ID");
  const clientSecretName = env("NETATMO_CLIENT_SECRET_NAME");
  const refreshTokenName = env("NETATMO_REFRESH_TOKEN_NAME");
  const table = new MeasurementTable(env("BIGQUERY_TABLE"), env("BIGQUERY_LOCATION"));

  const dateBegin = decideDateBegin(await table.getLatestTs(), Math.floor(Date.now() / 1000));

  const refreshToken = await readSecret(refreshTokenName);
  const tokens = await refreshTokens({
    clientId,
    clientSecret: await readSecret(clientSecretName),
    refreshToken,
  });
  // The old refresh token may no longer be valid, so save the new one before anything else.
  if (tokens.refreshToken !== refreshToken) {
    const version = await addSecretVersion(refreshTokenName, tokens.refreshToken);
    await destroyOldVersions(refreshTokenName, version);
  }

  // Call getmeasure only once per run to keep the load on Netatmo low.
  const measurements = await getMeasurements({
    accessToken: tokens.accessToken,
    deviceId,
    dateBegin,
  });
  if (measurements.length > 0) await table.append(measurements);
  console.log(`Appended ${measurements.length} measurements since ${iso(dateBegin)}`);
}

try {
  await main();
} catch (error) {
  console.error(error);
  process.exit(1);
}
