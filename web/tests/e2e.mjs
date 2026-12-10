import assert from "node:assert/strict";
import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright-core";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const webRoot = path.resolve(__dirname, "..");
const repoRoot = path.resolve(webRoot, "..");
const distDir = path.join(webRoot, "dist");
const screenshotPath = path.join(repoRoot, "audit", "ab-energy-preflight.png");

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".mjs": "application/javascript; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
};

function startServer() {
  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      const reqPath = (req.url || "/").split("?")[0];
      const rel = reqPath === "/" ? "index.html" : reqPath.replace(/^\/+/, "");
      const filePath = path.join(distDir, rel);
      if (!filePath.startsWith(distDir) || !fs.existsSync(filePath)) {
        res.writeHead(404);
        res.end("Not found");
        return;
      }
      const ext = path.extname(filePath);
      res.writeHead(200, { "Content-Type": MIME[ext] || "application/octet-stream" });
      fs.createReadStream(filePath).pipe(res);
    });
    server.listen(0, "127.0.0.1", () => {
      resolve(server);
    });
  });
}

const server = await startServer();
const port = server.address().port;
const baseUrl = `http://127.0.0.1:${port}/index.html`;

const browser = await chromium.launch({
  executablePath: "/usr/bin/chromium",
  args: ["--no-sandbox", "--headless=new"],
});

try {
  const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
  const errors = [];
  page.on("pageerror", (e) => errors.push(String(e)));
  page.on("console", (msg) => {
    if (msg.type() === "error") errors.push(msg.text());
  });

  await page.goto(baseUrl, { waitUntil: "networkidle" });
  await page.waitForSelector("#preset-select option", { state: "attached" });

  // 1. Default scenario_01: General Alberta 2026 -> PASS / PASS
  assert.equal(await page.textContent("#aer-outcome"), "PASS");
  assert.equal(await page.textContent("#fed-outcome"), "PASS");

  // 2. Peace River D084 override flips AER to FAIL
  await page.selectOption("#region", "peace_river");
  assert.equal(await page.textContent("#aer-outcome"), "FAIL");
  assert.match(await page.textContent("#aer-failing"), /D084-S3\.1-PEACE-RIVER-NO-ROUTINE-VENT/);

  // 3. 2030 manual ignition fails AER Directive 060 s. 7.1.2
  await page.selectOption("#region", "general_alberta");
  await page.fill("#installed_date", "2030-02-01");
  await page.fill("#evaluated_date", "2030-06-01");
  await page.selectOption("#flare_ignition_type", "manual");
  assert.equal(await page.textContent("#aer-outcome"), "FAIL");
  assert.match(await page.textContent("#aer-failing"), /D060-2030-S7\.1\.2-AUTO-IGNITION/);

  // 4. Switch to Audit Browser, verify real faults render and filter
  await page.click("#tab-audit");
  const initialRows = await page.locator("#audit-body tr").count();
  assert.ok(initialRows >= 20, `Expected >= 20 fault rows, got ${initialRows}`);
  await page.selectOption("#audit-kind", "stale_superseded_instrument");
  const staleRows = await page.locator("#audit-body tr").count();
  assert.ok(staleRows > 0 && staleRows < initialRows, "Expected stale_superseded_instrument filter to narrow rows");

  // 5. Switch back to Checker, load 2028 Equivalency Conflict scenario_09 & open Lean Proof Trace drawer for screenshot
  await page.click("#tab-checker");
  await page.selectOption("#preset-select", "8");
  assert.equal(await page.textContent("#aer-outcome"), "PASS");
  assert.equal(await page.textContent("#fed-outcome"), "FAIL");
  assert.match(await page.textContent("#conflict-title"), /Equivalency Conflict Detected/);

  await page.click("#open-trace-btn");
  await page.waitForSelector("#trace-drawer:not([hidden])");
  const traceText = await page.textContent("#trace-steps");
  assert.match(traceText, /AbEnergy\.Theorems\.federal_2028_new_facility_equivalency_conflict/);

  await page.screenshot({ path: screenshotPath, fullPage: false });
  assert.equal(errors.length, 0, `Unexpected browser console/page errors: ${errors.join("; ")}`);
  console.log(`E2E_OK: Passed all 5 Chromium assertions (auditRows=${initialRows}, staleRows=${staleRows}, screenshot=${screenshotPath})`);
} finally {
  await browser.close();
  server.close();
}
