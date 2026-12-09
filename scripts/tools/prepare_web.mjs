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
for (const name of [...files, "NotoColorEmoji.ttf"]) {
  revision.update(name).update(await readFile(join(output, name)));
}

const wasm = join(output, "index.wasm");
const bytes = await readFile(wasm);
const packed = brotliCompressSync(bytes, {
  params: { [constants.BROTLI_PARAM_QUALITY]: 9 },
});
await writeFile(wasm + ".br", packed);
await writeFile(join(output, "index.service.worker.js"), worker
  .replace("\"BUILD_REVISION\"", JSON.stringify(revision.digest("hex")))
  .replace("[\"BUILD_FILES\"]", JSON.stringify(files)));
