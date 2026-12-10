// Exploration helper: run a list of actions, then save a screenshot.
// usage: node shot.mjs out.png '[["wait",6000],["click",100,200],["wait",1000]]'
import { chromium } from 'playwright';
const [out, actionsJson = '[]'] = process.argv.slice(2);
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 393, height: 852 }, deviceScaleFactor: 1 });
await page.goto('http://localhost:8765/');
for (const [kind, a, b] of JSON.parse(actionsJson)) {
  if (kind === 'wait') await page.waitForTimeout(a);
  if (kind === 'click') await page.mouse.click(a, b);
  if (kind === 'wheel') { await page.mouse.move(196, 500); await page.mouse.wheel(0, a); }
  if (kind === 'shot') await page.screenshot({ path: a });
}
await page.screenshot({ path: out });
await browser.close();
