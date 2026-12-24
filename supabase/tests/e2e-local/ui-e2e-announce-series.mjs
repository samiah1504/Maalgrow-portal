// LOCAL end-to-end run of migration 067: an announcement to the investors of chosen series only.
import { createRequire } from "node:module";
import { execFileSync } from "node:child_process";
import { sign } from "./jwt.mjs";
const puppeteer = createRequire(new URL("../../../package.json", import.meta.url))("puppeteer-core");
const CHROME = process.env.CHROME ?? "/opt/pw-browsers/chromium-1194/chrome-linux/chrome";
const BASE = "http://localhost:3000";
const SHOTS = process.argv[2];
const P = {
  sa: ["a0000000-0000-0000-0000-0000000000a1", "sa@test.local"],
  admin: ["a0000000-0000-0000-0000-0000000000a2", "admin@test.local"],
  ops: ["a0000000-0000-0000-0000-0000000000a3", "ops@test.local"],
  fin: ["a0000000-0000-0000-0000-0000000000a4", "fin@test.local"],
  support: ["a0000000-0000-0000-0000-0000000000a5", "support@test.local"],
  officer: ["b0000000-0000-0000-0000-0000000000b1", "officer@test.local"],
  login: ["10000000-0000-0000-0000-0000000000c3", "login.only@test.local"],
  both: ["10000000-0000-0000-0000-0000000000c1", "both@test.local"],
};
let pass = 0, fail = 0;
const check = (name, ok, extra = "") => { if (ok) pass++; else fail++; console.log(`${ok ? "PASS" : "FAIL"}: ${name}${ok || !extra ? "" : ` — ${extra}`}`); };
const sql = (q) => execFileSync("psql", ["-d", "mr_e2e", "-Atc", q], { encoding: "utf8" }).trim();

function cookieFor(who) {
  const [id, email] = P[who];
  const exp = Math.floor(Date.now() / 1000) + 3600;
  const access_token = sign({ sub: id, role: "authenticated", aud: "authenticated", email, exp });
  const session = { access_token, token_type: "bearer", expires_in: 3600, expires_at: exp, refresh_token: "local",
    user: { id, email, aud: "authenticated", role: "authenticated", app_metadata: {}, user_metadata: {} } };
  return "base64-" + Buffer.from(JSON.stringify(session)).toString("base64url");
}
async function api(who, method, path, body) {
  const r = await fetch(BASE + path, { method, redirect: "manual",
    headers: { Cookie: `sb-127-auth-token=${cookieFor(who)}`, "Content-Type": "application/json" },
    body: body ? JSON.stringify(body) : undefined });
  return { status: r.status, body: await r.json().catch(() => ({})), location: r.headers.get("location") };
}


const browser = await puppeteer.launch({ executablePath: CHROME, args: ["--no-sandbox"] });
const page = await browser.newPage();
await page.setViewport({ width: 1440, height: 1000 });
const pageErrors = [];
page.on("pageerror", (e) => pageErrors.push(String(e)));
async function as(who) {
  // Leave the current page first: going to the same URL with a #section
  // does not reload, which would keep the previous person's view.
  await page.goto("about:blank");
  await page.deleteCookie(...(await page.cookies(BASE)));
  await page.setCookie({ name: "sb-127-auth-token", value: cookieFor(who), domain: "localhost", path: "/" });
}
async function go(path) { const r = await page.goto(BASE + path, { waitUntil: "networkidle0" }); return r?.status(); }
const text = () => page.evaluate(() => document.body.innerText);
async function toast(re) {
  const ok = await page.waitForFunction((src) => [...document.querySelectorAll("[data-sonner-toast]")].some((x) => new RegExp(src, "i").test(x.innerText)),
    { timeout: 15000 }, re.source).then(() => true).catch(() => false);
  if (!ok) console.log("   toasts:", await page.evaluate(() => [...document.querySelectorAll("[data-sonner-toast]")].map((x) => x.innerText).join(" | ")));
  return ok;
}
async function click(label, { exact = false, within = null, rowOnly = false } = {}) {
  const handle = await page.evaluateHandle((label, exact, within, rowOnly) => {
    const root = within ? [...document.querySelectorAll(rowOnly ? "tr" : "tr, li, div.rounded-lg")].find((r) => r.innerText.includes(within)) : document;
    return [...(root ?? document).querySelectorAll("button, a")].find((b) => {
      const t = b.textContent.trim();
      return (exact ? t === label : t.includes(label)) && !b.disabled;
    });
  }, label, exact, within, rowOnly);
  const el = handle.asElement();
  if (!el) throw new Error(`No enabled button "${label}"${within ? ` in "${within}"` : ""}`);
  await el.click();
}
const shot = (n) => page.screenshot({ path: `${SHOTS}/${n}.png`, fullPage: true });

// The seed: Both Products is currently invested in Series A; nobody is in Series B.
const both = "10000000-0000-0000-0000-0000000000c1";
const announcementsFor = (who) => Number(sql(`select count(*) from notifications where user_id = '${who}' and type = 'announcement'`));
const before = announcementsFor(both);

await as("sa");
await go("/admin/announcements");
await click("New Announcement");
await page.type("input[placeholder='Announcement title…']", "Series A update");
await page.type("textarea", "Hello Series A investors.\n\nThis is only for you.");
check("the audience offers Chosen series", !!(await page.$("[data-testid='audience-series']")));
await page.click("[data-testid='audience-series']");
check("choosing it shows the series to pick", !!(await page.$("[data-testid='series-A']")) && !!(await page.$("[data-testid='series-B']")));
await click("Publish");
check("publishing with no series chosen is refused", await toast(/Choose at least one series/));
await page.click("[data-testid='series-A']");
await shot("announce-01-series-A");
await click("Publish");
check("sent to Series A: the toast counts who received it", await toast(/Sent to 1 person/));
check("the Series A investor received it", announcementsFor(both) === before + 1);
check("…and nobody else did", sql(`select count(*) from notifications where type = 'announcement' and title = 'Series A update'`) === "1");
await new Promise((r) => setTimeout(r, 1500));
check("the list shows it went to Series A", (await text()).includes("Series A") && (await text()).includes("sent to 1 person"));
await shot("announce-02-list");

// Series B has nobody in it right now
const r = await api("sa", "POST", "/api/admin/announcements", { title: "B only", message: "Hi B", audience: "series", series: ["B"] });
check("to Series B: nobody is invested, so it reaches nobody", r.status === 200 && Number(r.body.recipients) === 0, JSON.stringify(r));
const bad = await api("sa", "POST", "/api/admin/announcements", { title: "x", message: "y", audience: "series", series: [] });
check("the server refuses a series announcement with no series", bad.status === 400, JSON.stringify(bad));
const ops = await api("ops", "POST", "/api/admin/announcements", { title: "x", message: "y", audience: "series", series: ["A"] });
check("operations cannot send one", ops.status >= 400, JSON.stringify(ops));

// What the investor sees
await as("both");
sql(`update investors set kyc_submitted_at = now() where email = 'both@test.local' and kyc_submitted_at is null`);
await go("/notifications");
check("the investor sees it in their notifications", (await text()).includes("Series A update"));

check("no browser errors", pageErrors.length === 0, pageErrors.join(" | "));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
