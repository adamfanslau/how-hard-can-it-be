// Validate .glb files with the Khronos glTF validator.
//   node tools/validate_glb.mjs build/models/characters/x.glb [more.glb …]
// Exits 1 if any file has errors. Warnings are printed but do not fail.
import { readFile } from "node:fs/promises";
import { basename } from "node:path";
import validator from "gltf-validator";

let failed = false;
for (const path of process.argv.slice(2)) {
  const bytes = new Uint8Array(await readFile(path));
  const report = await validator.validateBytes(bytes, { uri: basename(path), maxIssues: 50 });
  const { numErrors, numWarnings, messages } = report.issues;
  const info = report.info;
  const summary = [
    `${info.totalVertexCount} verts`,
    `${info.totalTriangleCount} tris`,
    `${info.materialCount} materials`,
    `${info.animationCount} animations`,
  ].join(", ");
  console.log(`[validate] ${path}: ${numErrors} errors, ${numWarnings} warnings (${summary})`);
  for (const message of messages) {
    if (message.severity <= 1) {
      const level = message.severity === 0 ? "error" : "warning";
      console.log(`  ${level} ${message.code} ${message.pointer ?? ""} ${message.message}`);
    }
  }
  if (numErrors > 0) failed = true;
}
process.exit(failed ? 1 : 0);
