import { existsSync, mkdirSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

if (process.platform !== "darwin") {
  process.exit(0);
}

const source = path.join(projectRoot, "native", "AmadeusScreenObserver.swift");
const output = path.join(projectRoot, "native", "AmadeusScreenObserver");
const moduleCache = path.join(tmpdir(), "amadeus-swift-module-cache");

if (!existsSync(source)) {
  console.error("Screen observer source is missing.");
  process.exit(1);
}

mkdirSync(path.dirname(output), { recursive: true });
mkdirSync(moduleCache, { recursive: true });
const result = spawnSync("swiftc", [
  "-module-cache-path",
  moduleCache,
  "-O",
  source,
  "-o",
  output,
  "-framework",
  "AppKit",
  "-framework",
  "ImageIO",
  "-framework",
  "ScreenCaptureKit",
  "-framework",
  "UniformTypeIdentifiers"
], { stdio: "inherit" });

if (result.error || result.status !== 0) {
  process.exit(result.status || 1);
}
