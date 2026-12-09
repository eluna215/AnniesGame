import { readFile, readdir } from "node:fs/promises";
import { createServer } from "node:http";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const host = "127.0.0.1";
const port = 24844;
const origin = `http://${host}:${port}`;
const profiles = fileURLToPath(new URL("../../server/profiles/", import.meta.url));
const maxBody = 256;
const time = new Intl.DateTimeFormat("en-US", {
  year: "numeric", month: "short", day: "numeric",
  hour: "numeric", minute: "2-digit", second: "2-digit", timeZoneName: "short",
});

async function savedProfiles(query) {
  let files;
  try {
    files = await readdir(profiles, { withFileTypes: true });
  } catch (error) {
    if (error.code === "ENOENT") return [];
    throw error;
  }

  const matching = [];
  for (const file of files) {
    if (!file.isFile()) continue;
    const match = /^p_([a-z]{2,12})\.json$/.exec(file.name);
    if (!match) continue;
    const name = match[1].toUpperCase();
    if (name.includes(query)) matching.push({ name, file: file.name });
  }
  matching.sort((left, right) => left.name.localeCompare(right.name));

  return Promise.all(matching.map(async ({ name, file }) => {
    try {
      const { saved } = JSON.parse(await readFile(join(profiles, file), "utf8"));
      const date = new Date(typeof saved === "number" && saved > 0 ? saved * 1000 : NaN);
      return { name, date: Number.isNaN(date.getTime()) ? null : date };
    } catch {
      return { name, date: null };
    }
  }));
}

function page(query = "", results = [], notice = "") {
  const listing = results.length ? `<table aria-label="Saved Bloomville profiles">
    <thead><tr><th scope="col">Profile</th><th scope="col">Last saved</th></tr></thead>
    <tbody>${results.map(({ name, date }) => `<tr><th scope="row">${name}</th><td>${date
      ? `<time datetime="${date.toISOString()}">${time.format(date)}</time>` : "Unavailable"}</td></tr>`).join("")}</tbody>
  </table>` : `<p class="result" role="status">${notice || (query ? "No matching profiles." : "No saved profiles yet.")}</p>`;
  return `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Bloomville profile lookup</title>
<style>
  :root { color-scheme: light; font: 17px system-ui, sans-serif; color: #303c42; background: #eff5ed; }
  * { box-sizing: border-box; }
  body { max-width: 46rem; margin: 8vh auto; padding: 1rem; }
  main { background: #fffaf0; border: 1px solid #cedbc9; border-radius: 24px; padding: clamp(1rem, 5vw, 2.4rem); }
  h1 { margin: 0 0 0.4rem; font-size: 1.65rem; }
  p { margin: 0 0 1.4rem; }
  label { display: block; margin-bottom: 0.45rem; font-weight: 600; }
  .row { display: flex; gap: 0.6rem; flex-wrap: wrap; }
  input, button { font: inherit; min-height: 44px; border-radius: 10px; }
  input { flex: 1 1 12rem; min-width: 0; border: 1px solid #72827a; padding: 0.5rem 0.8rem; }
  button { border: 0; padding: 0.5rem 1rem; background: #36624d; color: #fff; cursor: pointer; }
  a { align-content: center; padding: 0.5rem; color: #2d5843; }
  :focus-visible { outline: 3px solid #536e9b; outline-offset: 3px; }
  .result { margin: 1.2rem 0 0; padding: 1rem; border-radius: 12px; background: #e5f0df; }
  table { width: 100%; margin-top: 1.25rem; border-spacing: 0; text-align: left; }
  th, td { padding: 0.65rem 0.55rem; border-bottom: 1px solid #cedbc9; }
  thead { background: #e5f0df; }
</style>
<main>
  <h1>Bloomville profile lookup</h1>
  <p>Find when a player last saved to this PC.</p>
  <form method="post" action="/">
    <label for="name">Profile name</label>
    <div class="row">
      <input id="name" type="search" name="name" value="${query}" maxlength="12" pattern="[A-Za-z]{0,12}" placeholder="Type part of a name" autocomplete="off" autocapitalize="characters" spellcheck="false">
      <button type="submit">Search</button>
      ${query ? '<a href="/">Show all</a>' : ""}
    </div>
  </form>
  ${listing}
</main>
</html>`;
}

function respond(res, status, html) {
  res.writeHead(status, {
    "Content-Type": "text/html; charset=utf-8",
    "Cache-Control": "no-store",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'",
    "Cross-Origin-Resource-Policy": "same-origin",
    "Referrer-Policy": "same-origin",
    "X-Content-Type-Options": "nosniff",
  });
  res.end(html);
}

const server = createServer({ headersTimeout: 5000, requestTimeout: 5000, maxHeaderSize: 4096 }, async (req, res) => {
  if (req.headers.host !== `${host}:${port}`) {
    return respond(res, 403, "Open this page from its local address.");
  }
  if (req.url !== "/") return respond(res, 404, "Page not found.");
  if (req.method !== "GET" && req.method !== "POST") return respond(res, 405, "Method not allowed.");

  let query = "";
  try {
    if (req.method === "POST") {
      if (req.headers.origin !== origin) return respond(res, 403, "Open the local lookup form to search.");
      const size = Number(req.headers["content-length"]);
      if (req.headers["content-type"] !== "application/x-www-form-urlencoded" || !Number.isInteger(size) || size < 1 || size > maxBody) {
        return respond(res, 400, page("", [], "Enter up to 12 letters."));
      }
      const chunks = [];
      for await (const chunk of req) chunks.push(chunk);
      const value = (new URLSearchParams(Buffer.concat(chunks).toString("utf8")).get("name") ?? "").trim();
      if (!/^[A-Za-z]{0,12}$/.test(value)) {
        return respond(res, 400, page("", [], "Enter up to 12 letters."));
      }
      query = value.toUpperCase();
    }
    respond(res, 200, page(query, await savedProfiles(query)));
  } catch {
    if (!res.destroyed) respond(res, 500, page(query, [], "The saved profiles could not be read."));
  }
});

server.on("error", error => {
  console.error(`Bloomville profile lookup could not start (${error.code}).`);
  process.exitCode = 1;
});
server.listen(port, host, () => console.log(`Bloomville profile lookup: ${origin}/`));
