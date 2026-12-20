// Capture the staged export in an isolated WebKit context. Inspect the PNGs
// for clipping, unreadable labels, missing icons and unexpected overlays.
const fs = require("node:fs");
const path = require("node:path");
const { createServer } = require("node:http");
const assert = require("node:assert/strict");
const { webkit, chromium, devices } = require("playwright");

const stage = path.resolve(process.argv[2] || "build/web");
let serving = stage;
const output = path.resolve("build/web-review");
const types = {
  html: "text/html", js: "application/javascript", wasm: "application/wasm",
  png: "image/png", json: "application/json", ttf: "font/ttf",
  pck: "application/octet-stream",
};
const server = createServer((req, res) => {
  const name = req.url.split("?")[0].slice(1) || "index.html";
  res.setHeader("Cache-Control", "no-cache");
  if (name === "other-tab") {
    return res.writeHead(200, {"Content-Type": "text/html"}).end("<title>Second tab</title>");
  }
  const type = types[path.extname(name).slice(1)];
  if (req.method !== "GET" || !type || !/^(index[.\w-]*|NotoColorEmoji\.ttf)$/.test(name)) {
    return res.writeHead(404).end();
  }
  const br = name === "index.wasm" && req.headers["accept-encoding"]?.includes("br")
    && fs.existsSync(path.join(serving, name + ".br"));
  const data = fs.createReadStream(path.join(serving, br ? name + ".br" : name));
  if (br) res.setHeader("Content-Encoding", "br");
  data.on("error", () => res.writeHead(404).end());
  res.setHeader("Content-Type", type);
  data.pipe(res);
});

async function expectShot(page, key, expected = true) {
  await page.waitForFunction(({key, expected}) => {
    const state = {};
    window.bloomvilleShot(state);
    return state[key] === expected;
  }, {key, expected}, {timeout: 8000}).catch(() => {
    throw new Error("Expected " + key + " = " + expected + " at " + page.url());
  });
}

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
    const themes = {
      menu_arcade: "arcade", game_mailsort: "post", game_chef: "cafe", p_chef: "cafe",
      p_grocery: "grocery", town_grocery: "grocery", town_bakery: "bakery",
      kitchen: "kitchen", cupboard: "kitchen", house_walk: "kitchen", bubble_bath: "bathroom",
      p_farm: "farm", p_fish: "beach", game_bank: "bank", town_daycare: "daycare",
    };
    for (const [width, height, scenes] of [
      [1180, 820, ["careers", "pet_visit", "meal", "park", "beach", "game_coinsort", "blueprint", "map", "menu_arcade", "game_mailsort", "game_chef", "p_cake", "p_goal", "p_grocery", "p_chef", "kitchen", "bubble_bath", "studio_marker", "gate", "town_bakery", "town_grocery", "house_walk", "town_daycare", "game_art_paint"]],
      [820, 1180, ["game_chef", "two_pool", "jobs", "map", "menu_vending", "game_bank", "p_hunt", "p_farm", "p_fish", "cupboard", "night", "town_grocery", "home", "game_art_dots"]],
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
          page.goto(url + "/?shot=" + scene + (scene === "home" ? "#performance" : "")),
        ]);
        assert.equal(await page.locator("#timing").isVisible(), scene === "home");
        await capture(scene);
        if (themes[scene]) await expectShot(page, "theme", themes[scene]);
        const sounds = {park: "park", beach: "shore", p_fish: "shore", p_farm: "park",
          kitchen: "kitchen", house_walk: "kitchen", game_chef: "kitchen", p_chef: "kitchen"};
        if (sounds[scene]) await expectShot(page, "ambience", sounds[scene]);
        if (scene === "game_chef") {
          const state = () => page.evaluate(() => {
            const result = {};
            window.bloomvilleShot(result);
            return result;
          });
          const tap = (x,y) => page.touchscreen.tap(Math.round(width*x/960), Math.round(height/2+(y-270)*width/960));
          const ingredient = (await state()).ingredient;
          await tap(200+112*ingredient, 470);
          await page.waitForFunction(() => {
            const result = {};
            window.bloomvilleShot(result);
            return !result.busy && result.station >= 0;
          }, null, {timeout: 6000});
          const station = (await state()).station;
          if (station < 3) {
            await tap(146+167*station, 213);
            await expectShot(page, "station", 3);
          }
          await tap(647, 213);
          await expectShot(page, "plated", 1);
          await capture("chef-first-plate");
        }
        if (scene === "kitchen") {
          await page.touchscreen.tap(790, 363);
          await expectShot(page, "recipe", 1);
          await page.touchscreen.tap(1000, 165);
          await expectShot(page, "cupboardOpen");
          await page.touchscreen.tap(918, 260);
          await page.touchscreen.tap(180, 545);
          await expectShot(page, "counter", 1);
          await capture("cupboard-to-counter");
        }
        if (scene === "bubble_bath") {
          for (const x of [310, 870]) await page.touchscreen.tap(x, 462);
          for (const x of [525, 655]) await page.touchscreen.tap(x, 415);
          await expectShot(page, "washed", 4);
          await page.touchscreen.tap(1033, 285);
          await expectShot(page, "rinsed");
          await capture("bath-rinsed");
        }
        if (scene === "p_grocery" || scene === "p_farm") {
          const scale = width / 960;
          const touch = (x, y) => page.touchscreen.tap(
            Math.round(x * scale), Math.round(height / 2 + (y - 270) * scale));
          if (scene === "p_farm") {
            await touch(83, 405);
            await expectShot(page, "ripe");
            await touch(83, 405);
            await touch(480, 227);
          } else {
            await touch(71, 175);
            await touch(456, 393);
          }
          await expectShot(page, "placed", 1);
          await capture(scene + "-collected");
        }
        if (scene === "p_cake" || scene === "p_hunt") {
          // The other player has already queued the second item.
          const scale = width / 960;
          const touch = (x, y) => page.touchscreen.tap(
            Math.round(x * scale), Math.round(height / 2 + (y - 270) * scale));
          if (scene === "p_cake") {
            await touch(120, 404);
            await touch(480, 246);
          } else {
            await touch(145, 217);
            await touch(480, 399);
          }
          await expectShot(page, "walked");
          await expectShot(page, "placed", 2);
          await capture(scene + "-together");
        }
        if (scene === "game_mailsort") {
          const mailbox = await page.evaluate(() => {
            const state = {};
            window.bloomvilleShot(state);
            return state.box;
          });
          await page.touchscreen.tap(Math.round(590 + (mailbox - 1) * 164 * width / 960), 600);
          await expectShot(page, "points", 1);
          await capture("delivered-letter");
          await expectShot(page, "points", 1);
        }
        if (scene === "game_bank") {
          await page.mouse.move(244, 757);
          await page.mouse.down();
          await page.mouse.move(641, 584, {steps: 9});
          await page.mouse.up();
          await expectShot(page, "paid", 1);
          await capture("coin-on-tray");
        }
        if (scene === "menu_arcade") {
          await page.mouse.move(129, 252);
          await page.mouse.down();
          await page.mouse.move(376, 265, {steps: 6});
          await page.mouse.up();
          await expectShot(page, "room", "intro_balloons");
          await capture("arcade-token");
        }
        if (scene === "menu_vending") {
          await page.touchscreen.tap(248, 600);
          await expectShot(page, "coins", 45);
          await capture("bought-apple");
          await expectShot(page, "coins", 45);
        }
        if (scene === "town_grocery") {
          const grab = (x, y) => page.touchscreen.tap(Math.round(x * width / 960),
            Math.round(height / 2 + (y - 198) * width / 960));
          await grab(67, 147);
          await expectShot(page, "items", 1);
          await grab(263, 147);
          await expectShot(page, "items", 2);
          for (const [i, x] of [685, 785, 889].entries()) {
            await grab(x, 170);
            await expectShot(page, "market", i + 1);
          }
          await capture("packed");
        }
        if (scene === "house_walk") {
          await page.touchscreen.tap(1102, 511);
          await expectShot(page, "room", "room_bedroom");
          await expectShot(page, "theme", "bedroom");
          await expectShot(page, "ambience", "");
          await capture("upstairs");
        }
        if (scene === "map" && width === 1180) {
          await page.touchscreen.tap(494, 217);
          await expectShot(page, "school");
          await capture("school-via-map");
        }
        if (scene === "home") {
          const timing = page.locator("#timing button");
          await timing.tap();
          await page.touchscreen.tap(415, 331);
          await expectShot(page, "bird");
          await capture("bird");
          await page.touchscreen.tap(370, 1140);
          await expectShot(page, "petCare");
          await capture("pet-care");
          await timing.tap();
          const report = await page.locator("#timing output").innerText();
          assert.match(report, /[1-9]\d* intervals/);
          assert.match(report, /2 taps to next frame/);
          console.log("WebKit sample", report.replaceAll("\n", " | "));
          await capture("timing");
          await timing.tap();
          assert.equal(await timing.innerText(), "Measure 60s");
        }
        if (scene === "game_art_paint") {
          // Two horizontal strokes should stay separate even with the pointer
          // held down while the sheet switches to the portrait layout.
          await page.mouse.move(475, 360);
          await page.mouse.down();
          await page.mouse.move(580, 360, { steps: 8 });
          await expectShot(page, "pressed");
          await page.setViewportSize({width: 820, height: 1180});
          await expectShot(page, "pressed", false);
          await page.mouse.move(320, 550);
          await page.mouse.up();
          await page.mouse.down();
          await page.mouse.move(430, 550, { steps: 8 });
          await page.mouse.up();
          await expectShot(page, "strokes", 2);
          await expectShot(page, "pressed", false);
          await capture("paint-after-rotation");
        }
      }
    }
    if (errors.length) throw new Error(errors.slice(0, 8).join("\n"));
  } finally {
    await browser.close();
  }
  if (process.argv[3]) await checkUpgrade(url, path.resolve(process.argv[3]), process.argv[4]);
}

function revision(dir) {
  return fs.readFileSync(path.join(dir, "index.service.worker.js"), "utf8").match(/[a-f0-9]{64}/)[0];
}

async function checkUpgrade(url, previous, fixture) {
  const target = revision(stage);
  assert.notEqual(revision(previous), target, "The two exports must be different builds");
  const key = "bloomville:user://save.dat";
  const saved = fs.readFileSync(fixture).toString("base64");
  serving = previous;
  const browser = await chromium.launch({
    channel: "chrome", args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
  });
  try {
    const context = await browser.newContext({viewport: {width: 1024, height: 650}, hasTouch: true});
    const page = await context.newPage();
    const errors = [];
    page.on("pageerror", err => errors.push(err.message));
    page.on("console", msg => {
      if (/SCRIPT ERROR|FLOW FAIL|WebGL.*fail/i.test(msg.text())) errors.push(msg.text());
    });
    const readSave = () => page.evaluate(name => localStorage.getItem(name), key);
    const ready = version => page.waitForFunction(version =>
      document.querySelector("#loading")?.hidden && window.bloomvilleOfflineReady &&
      navigator.serviceWorker.controller && [...document.scripts].some(s => s.text.includes(version)),
      version, {timeout: 90000});
    // Seed the first load only. A reload must use the game's own saved bytes.
    await page.addInitScript(({url, key, saved}) => {
      if (location.origin === url && !sessionStorage.getItem("seeded")) {
        localStorage.setItem(key, saved);
        sessionStorage.setItem("seeded", "yes");
      }
    }, {url, key, saved});
    await page.goto(url);
    await ready(revision(previous));
    console.log("Previous export loaded with the disposable transfer save");
    await page.waitForTimeout(600);
    await page.touchscreen.tap(512, 369);
    await page.waitForTimeout(700);
    await page.touchscreen.tap(224, 390);
    await page.waitForTimeout(700);
    await page.screenshot({path: path.join(output, "upgrade-playing.png")});

    // A lightweight second controlled tab tests whether the worker gets stuck
    // waiting for every page to close, without running a second game engine.
    const other = await context.newPage();
    await other.goto(url + "/other-tab");
    assert.ok(await other.evaluate(() => !!navigator.serviceWorker.controller));
    await other.evaluate(() => window.originalTab = true);
    await page.bringToFront();
    serving = stage;
    await page.evaluate(() => {
      window.originalTab = true;
      window.dispatchEvent(new Event("online"));
    });
    await page.locator("#update-banner").waitFor({state: "visible", timeout: 90000});
    assert.ok(await page.evaluate(() => window.bloomvilleUpdateReady));
    const lastGood = await readSave();
    assert.ok(lastGood);
    await page.evaluate(key => {
      window.realSetItem = Storage.prototype.setItem;
      Storage.prototype.setItem = function(name, value) {
        if (name === key) throw new DOMException("Blocked test save", "QuotaExceededError");
        return window.realSetItem.call(this, name, value);
      };
    }, key);
    await page.locator("#apply-update").tap();
    await page.waitForFunction(() => /couldn['’]t save/.test(document.querySelector("#update-message").textContent));
    assert.ok(await page.evaluate(() => window.originalTab));
    assert.equal(await readSave(), lastGood);
    console.log("Blocked write kept the tab open and the last good save intact");
    await page.evaluate(() => { Storage.prototype.setItem = window.realSetItem; });
    await page.waitForTimeout(1000);
    await page.locator("#apply-update").tap();
    await ready(target);
    assert.ok(await page.evaluate(() => !window.originalTab && document.querySelector("#update-banner").hidden));
    assert.ok(await other.evaluate(() => window.originalTab));
    const carried = await readSave();
    assert.notEqual(carried, saved, "Play must produce a fresh save before the update");
    const data = Buffer.from(carried, "base64");
    for (const field of ["Annie", "Biscuit", "Transfer test"]) {
      assert.ok(data.includes(Buffer.from(field)), "Updated save missing " + field);
    }
    await context.setOffline(true);
    await page.reload();
    await ready(target);
    assert.equal(await readSave(), carried);
    assert.deepEqual(errors, []);
    console.log("Two-tab update, touch retry, save continuity and offline reload passed");
  } finally {
    await browser.close();
  }
}

check().catch(err => {
  console.error(err.stack);
  process.exitCode = 1;
}).finally(() => {
  server.closeAllConnections();
  server.close();
});
