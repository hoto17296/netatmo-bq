import { SecretManagerServiceClient } from "@google-cloud/secret-manager";

const client = new SecretManagerServiceClient();

/** @param secret Resource name in the form of "projects/{project}/secrets/{secret}" */
export async function readSecret(secret: string): Promise<string> {
  const [version] = await client.accessSecretVersion({ name: `${secret}/versions/latest` });
  const value = version.payload?.data?.toString().trim();
  if (!value) throw new Error(`Secret is empty: ${secret}`);
  return value;
}

/** Adds a new version. Call destroyOldVersions with the returned name to clean up. */
export async function addSecretVersion(secret: string, value: string): Promise<string> {
  const [version] = await client.addSecretVersion({
    parent: secret,
    payload: { data: Buffer.from(value) },
  });
  if (!version.name) throw new Error(`Failed to add a version: ${secret}`);
  return version.name;
}

export async function destroyOldVersions(secret: string, keep: string): Promise<void> {
  const [versions] = await client.listSecretVersions({ parent: secret, filter: "state:ENABLED" });
  for (const { name } of versions) {
    if (name && name !== keep) await client.destroySecretVersion({ name });
  }
}
