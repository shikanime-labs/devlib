import { expect, it } from "vitest";

it("adds numbers", () => {
  expect(1 + 1).toBe(2);
});

it("fails on purpose @broken", () => {
  expect(1 + 1).toBe(3);
});
