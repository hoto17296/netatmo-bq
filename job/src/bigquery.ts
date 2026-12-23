import { BigQuery } from "@google-cloud/bigquery";
import type { Measurement } from "./netatmo.ts";

export class MeasurementTable {
  private readonly bigquery: BigQuery;

  /** @param table Table ID in the form of "project.dataset.table" */
  constructor(
    private readonly table: string,
    location: string,
  ) {
    this.bigquery = new BigQuery({ projectId: table.split(".")[0], location });
  }

  /** Returns the latest ts as Unix time in seconds, or null if the table is empty. */
  async getLatestTs(): Promise<number | null> {
    const [rows] = await this.bigquery.query(
      `SELECT UNIX_SECONDS(MAX(ts)) AS ts FROM \`${this.table}\``,
    );
    return rows[0]?.ts ?? null;
  }

  /** Appends the measurements. */
  async append(measurements: Measurement[]): Promise<void> {
    await this.bigquery.query({
      query: insertQuery(this.table),
      params: { rows: JSON.stringify(measurements) },
    });
  }
}

export function insertQuery(table: string): string {
  return `
    INSERT INTO \`${table}\` (ts, temperature, co2, humidity, pressure, noise)
    SELECT
      TIMESTAMP_SECONDS(CAST(JSON_VALUE(r, '$.ts') AS INT64)),
      CAST(JSON_VALUE(r, '$.temperature') AS FLOAT64),
      CAST(CAST(JSON_VALUE(r, '$.co2') AS FLOAT64) AS INT64),
      CAST(CAST(JSON_VALUE(r, '$.humidity') AS FLOAT64) AS INT64),
      CAST(JSON_VALUE(r, '$.pressure') AS FLOAT64),
      CAST(CAST(JSON_VALUE(r, '$.noise') AS FLOAT64) AS INT64)
    FROM UNNEST(JSON_QUERY_ARRAY(@rows)) AS r
  `;
}
