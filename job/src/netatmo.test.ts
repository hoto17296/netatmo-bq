import { expect, test } from "bun:test";
import { decideDateBegin, parseMeasurements } from "./netatmo.ts";

const now = 1_800_000_000;

test("continues right after the latest stored row", () => {
  const latestTs = now - 86400;
  expect(decideDateBegin(latestTs, now)).toBe(latestTs + 150);
});

test("starts from the latest window when the table is empty", () => {
  expect(decideDateBegin(null, now)).toBe(now - 1024 * 300);
});

test("parses measurements including nulls", () => {
  expect(parseMeasurements({ "1700000000": [21.5, 600, 45, 1013.2, null] })).toEqual([
    { ts: 1700000000, temperature: 21.5, co2: 600, humidity: 45, pressure: 1013.2, noise: null },
  ]);
});

test("accepts an empty body and rejects an unexpected one", () => {
  expect(parseMeasurements([])).toEqual([]);
  expect(() => parseMeasurements(undefined)).toThrow();
  expect(() => parseMeasurements([{ beg_time: 1, value: [] }])).toThrow();
});
