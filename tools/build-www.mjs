// Turns the published web page into the Android app's www/index.html.
// Usage: node tools/build-www.mjs path/to/page.html
import { readFileSync, writeFileSync } from "node:fs";

const OUT = new URL("../www/index.html", import.meta.url);
let html = readFileSync(process.argv[2], "utf8");

function swap(what, re, to) {
  const n = (html.match(new RegExp(re.source, re.flags.replace("g", "") + "g")) || []).length;
  if (n !== 1) throw new Error(`${what}: expected 1 match, found ${n}`);
  html = html.replace(re, () => to);
}

const LATIN = "U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD";
const EXT = "U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF";
const face = (family, file, weight, range) =>
  `@font-face{font-family:'${family}';font-style:normal;font-display:swap;font-weight:${weight};src:url(fonts/${file}) format('woff2');unicode-range:${range}}\n`;
const FONTS =
  face("Sora", "sora-latin-ext-wght-normal.woff2", "100 800", EXT) +
  face("Sora", "sora-latin-wght-normal.woff2", "100 800", LATIN) +
  face("DM Sans", "dm-sans-latin-ext-wght-normal.woff2", "100 1000", EXT) +
  face("DM Sans", "dm-sans-latin-wght-normal.woff2", "100 1000", LATIN);

swap("title", /<title>[^<]*<\/title>/, "<title>Daily Expenses</title>");
swap("search description", /<meta name="claude:search"[^>]*>\n/, "");
html = html.replace(/<link rel="preconnect"[^>]*>\n/g, "");
// The app works offline, so fonts come from the app instead of Google.
swap("font link", /<link rel="stylesheet" href="https:\/\/fonts\.googleapis\.com[^>]*>\n/, "");
swap("style tag", /<style>\n/, "<style>\n" + FONTS);
// Editor-only live reload helper.
swap("reload helper", /<script type="module">const h=self\.claude\?\.hot[\s\S]*?<\/script>\n?/, "");
// Only used where Claude is available, which it is not inside the app.
swap("speaker note", /The speaker is from [^"\\]*/, "");
swap("settings path", /under Apps, Expenses, Permissions/, "under Apps, Daily Expenses, Permissions");

if (/fonts\.googleapis|claude\?\.hot|claude:search/.test(html)) throw new Error("web-only code left in the page");
writeFileSync(OUT, html);
console.log(`www/index.html written, ${html.length} characters`);
