// Browser smoke test for the web build (CI). Serves nothing itself: expects
// build/web on http://localhost:8060. Opens it in headless Chrome (WebGL via
// SwiftShader), waits for the engine to boot, screenshots the title screen,
// starts a game with Enter, screenshots the Nest. Fails on script errors or
// a page crash. Usage: node tools/web/smoke.mjs <out_dir>
import { chromium } from "playwright-core";
import fs from "node:fs";

const out = process.argv[2] || "shots";
fs.mkdirSync(out, { recursive: true });
const browser = await chromium.launch({
  executablePath: process.env.CHROME || "/usr/bin/google-chrome",
  args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist", "--autoplay-policy=no-user-gesture-required"],
});
const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
const log = [];
page.on("console", (m) => log.push(`[${m.type()}] ${m.text()}`));
page.on("pageerror", (e) => log.push(`[pageerror] ${e.message}`));

await page.goto("http://localhost:8060/index.html");
// The default shell removes #status once the engine has started.
await page.waitForFunction(() => !document.getElementById("status"), null, { timeout: 90000 });
await page.waitForTimeout(5000);
await page.screenshot({ path: `${out}/web_title.png` });
await page.mouse.click(640, 120); // a user gesture, so the browser lets audio start
await page.keyboard.press("Space"); // jump = accept on the title
await page.waitForTimeout(5000);
await page.screenshot({ path: `${out}/web_nest.png` });

// Laptop browsers: window sizes that scale the 640x360 view by a fraction,
// at the common display densities, to check that text stays clean.
for (const [w, h, dpr] of [[1366, 657, 1], [1536, 730, 1.25], [1440, 789, 2]]) {
  const ctx = await browser.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
  const p = await ctx.newPage();
  p.on("pageerror", (e) => log.push(`[pageerror] ${e.message}`));
  await p.goto("http://localhost:8060/index.html");
  await p.waitForFunction(() => !document.getElementById("status"), null, { timeout: 90000 });
  await p.waitForTimeout(4000);
  await p.screenshot({ path: `${out}/web_laptop_${w}x${h}@${dpr}_title.png` });
  await p.mouse.click(w / 2, 100);
  await p.keyboard.press("Space");
  await p.waitForTimeout(4000);
  await p.screenshot({ path: `${out}/web_laptop_${w}x${h}@${dpr}_nest.png` });
  await ctx.close();
}
await browser.close();

console.log(log.join("\n"));
const bad = log.filter((l) => /SCRIPT ERROR|Parse Error|Failed to load script|\[pageerror\]/.test(l));
if (bad.length) {
  console.error("Web smoke test failed:\n" + bad.join("\n"));
  process.exit(1);
}
console.log("WEB SMOKE OK");
