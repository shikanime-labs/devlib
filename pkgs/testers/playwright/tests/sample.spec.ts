import { pathToFileURL } from "node:url";
import { expect, test } from "@playwright/test";

test("counts clicks", async ({ page }) => {
  await page.goto(pathToFileURL("index.html").href);
  await page.getByRole("button").click();
  await expect(page.getByRole("button")).toHaveText("Count: 1");
});

test("fails on purpose @broken", async ({ page }) => {
  await page.goto(pathToFileURL("index.html").href);
  await expect(page).toHaveTitle("Another title", { timeout: 100 });
});
