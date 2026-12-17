// Capture the staged export in an isolated WebKit context. Inspect the PNGs
// for clipping, unreadable labels, missing icons and unexpected overlays.
const fs = require("node:fs");
const path = require("node:path");
const { createServer } = require("node:http");
const { webkit, devices } = require("playwright");

const stage = path.resolve(process.argv[2] || "build/web");
const output = path.resolve("build/web-review");
const types = {
  html: "text/html", js: "application/javascript", wasm: "application/wasm",
  png: "image/png", json: "application/json", ttf: "font/ttf",
  pck: "application/octet-stream",
};
const server = createServer((req, res) => {
  const name = req.url.split("?")[0].slice(1) || "index.html";
  const type = types[path.extname(name).slice(1)];
  if (req.method !== "GET" || !type || !/^(index[.\w-]*|NotoColorEmoji\.ttf)$/.test(name)) {
    return res.writeHead(404).end();
  }
  const br = name === "index.wasm" && req.headers["accept-encoding"]?.includes("br")
    && fs.existsSync(path.join(stage, name + ".br"));
  const data = fs.createReadStream(path.join(stage, br ? name + ".br" : name));
  if (br) res.setHeader("Content-Encoding", "br");
  data.on("error", () => res.writeHead(404).end());
  res.setHeader("Content-Type", type);
  data.pipe(res);
});

async function check() {
  fs.mkdirSync(output, {recursive: true});
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  const url = "http://127.0.0.1:" + server.address().port;
  const browser = await webkit.launch();
  try {
    const page = await browser.newPage({
      ...devices["iPad (gen 7) landscape"], deviceScaleFactor: 1, serviceWorkers: "block",
    });
    const errors = [];
    page.on("response", response => {
      if (response.status() >= 400) errors.push("HTTP " + response.status() + " " + response.url());
    });
    page.on("pageerror", error => errors.push(error.message));
    page.on("console", msg => {
      if (/SCRIPT ERROR|ERROR:|FLOW FAIL|WebGL.*fail/i.test(msg.text())) errors.push(msg.text());
    });
    for (const [width, height, scenes] of [
      [1180, 820, ["map", "town_bakery", "town_daycare", "game_art_paint"]],
      [820, 1180, ["map", "night", "home", "game_art_dots"]],
    ]) {
      await page.setViewportSize({width, height});
      const capture = async name => {
        await page.waitForTimeout(350);
        const size = page.viewportSize();
        const file = path.join(output, size.width + "x" + size.height + "-" + name + ".png");
        await page.screenshot({path: file});
        console.log(file);
      };
      for (const scene of scenes) {
        await Promise.all([
          page.waitForEvent("console", {
            predicate: msg => msg.text().includes("shot ready: " + scene), timeout: 45000,
          }),
          page.goto(url + "/?shot=" + scene),
        ]);
        await capture(scene);
        if (scene === "map" && width === 1180) {
          await page.touchscreen.tap(494, 217);
          await page.waitForTimeout(900);
          await capture("school-via-map");
        }
        if (scene === "home") {
          await page.touchscreen.tap(415, 331);
          await page.waitForTimeout(900);
          await capture("bird");
          await page.touchscreen.tap(370, 1140);
          await capture("pet-care");
        }
        if (scene === "game_art_paint") {
          // Two horizontal strokes should stay separate even with the pointer
          // held down while the sheet switches to the portrait layout.
          await page.mouse.move(475, 360);
          await page.mouse.down();
          await page.mouse.move(580, 360, { steps: 8 });
          await page.setViewportSize({width: 820, height: 1180});
          await page.waitForTimeout(600);
          await page.mouse.move(320, 550);
          await page.mouse.up();
          await page.mouse.down();
          await page.mouse.move(430, 550, { steps: 8 });
          await page.mouse.up();
          await capture("paint-after-rotation");
        }
      }
    }
    if (errors.length) throw new Error(errors.slice(0, 8).join("\n"));
  } finally {
    await browser.close();
  }
}

check().catch(err => {
  console.error(err.message);
  process.exitCode = 1;
}).finally(() => {
  server.closeAllConnections();
  server.close();
});
