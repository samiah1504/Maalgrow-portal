// LOCAL end-to-end run: the investor report downloads as a real PDF (for investors without email).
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
const shot = (n) => page.screenshot({ path: `${SHOTS}/${n}.png`, fullPage: true });

// Any investment the seed (or an earlier suite) left, and its cycle
const [inv, cycleId] = sql(`select i.id || '|' || i.cycle_id from investments i join cycles c on c.id = i.cycle_id
  join series s on s.id = c.series_id where s.name = 'A' and i.status <> 'cancelled' order by i.created_at limit 1`).split("|");
const name = sql(`select inv.full_name from investments i join investors inv on inv.id = i.investor_id where i.id='${inv}'`);

// The download itself, as an administrator
const r = await fetch(`${BASE}/api/admin/mudarabah/report?cycleId=${cycleId}&investmentId=${inv}&format=pdf`, {
  headers: { Cookie: `sb-127-auth-token=${cookieFor("sa")}` } });
const bytes = Buffer.from(await r.arrayBuffer());
const cd = r.headers.get("content-disposition") ?? "";
check("the report downloads as a PDF file", r.status === 200 && r.headers.get("content-type") === "application/pdf"
  && bytes.subarray(0, 5).toString() === "%PDF-", `${r.status} ${r.headers.get("content-type")} ${bytes.subarray(0, 20)}`);
check("…saved as an attachment named for the series, cycle and investor",
  /^attachment; filename="MaalGrow-Series-A-.*-Statement-.+\.pdf"$/.test(cd) && cd.includes(name.split(" ")[0]), cd);
check("…with every page of the report", (bytes.toString("latin1").match(/\/Type\s*\/Page[^s]/g) ?? []).length >= 3);
const html = await fetch(`${BASE}/api/admin/mudarabah/report?cycleId=${cycleId}&investmentId=${inv}`, {
  headers: { Cookie: `sb-127-auth-token=${cookieFor("sa")}` } });
check("without format=pdf it is still the HTML preview", (html.headers.get("content-type") ?? "").startsWith("text/html"));
const denied = await fetch(`${BASE}/api/admin/mudarabah/report?cycleId=${cycleId}&investmentId=${inv}&format=pdf`, {
  headers: { Cookie: `sb-127-auth-token=${cookieFor("ops")}` } });
check("staff outside super admin and administrator cannot download it", denied.status === 403, denied.status);

// The button on the page
await as("sa");
await go("/admin/mudarabah/report");
check("the report page has a Download PDF button", (await text()).includes("Download PDF"));
await shot("report-pdf-01-page");

check("no browser errors", pageErrors.length === 0, pageErrors.join(" | "));
console.log(`\n${pass} passed, ${fail} failed`);
await browser.close();
process.exit(fail ? 1 : 0);
