import { createHash } from "node:crypto";
import { copyFile, readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { brotliCompressSync, constants } from "node:zlib";

const output = process.argv[2];
const manifestPath = join(output, "index.manifest.json");
const manifest = JSON.parse(await readFile(manifestPath, "utf8"));
await copyFile(join(output, "index.180x180.png"), join(output, "index.apple-touch-icon.png"));

const files = [
  "index.html",
  "index.js",
  "index.pck",
  "index.wasm",
  "index.png",
  "index.icon.png",
  "index.apple-touch-icon.png",
  "index.audio.worklet.js",
  "index.audio.position.worklet.js",
  "index.manifest.json",
  "index.offline.html",
  ...manifest.icons.map(({ src }) => src),
];

const worker = await readFile(new URL("./web_service_worker.js", import.meta.url), "utf8");
const revision = createHash("sha256").update(worker);
const htmlPath = join(output, "index.html");
const html = await readFile(htmlPath, "utf8");
const releaseMarker = "BLOOMVILLE_BUILD_REVISION";
if (!html.includes(releaseMarker)) throw new Error("Missing Bloomville release marker in the exported HTML");
for (const name of [...files, "NotoColorEmoji.ttf"]) {
  revision.update(name).update(await readFile(join(output, name)));
}
const buildRevision = revision.digest("hex");

const wasm = join(output, "index.wasm");
const bytes = await readFile(wasm);
const packed = brotliCompressSync(bytes, {
  params: { [constants.BROTLI_PARAM_QUALITY]: 9 },
});
await writeFile(wasm + ".br", packed);
await writeFile(htmlPath, html.replace(releaseMarker, buildRevision));
await writeFile(join(output, "index.service.worker.js"), worker
  .replace("\"BUILD_REVISION\"", JSON.stringify(buildRevision))
  .replace("[\"BUILD_FILES\"]", JSON.stringify(files)));
