#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
node --input-type=module - "$root" <<'JS'
import assert from "node:assert/strict";
import { readFileSync, readdirSync, existsSync } from "node:fs";
import * as path from "node:path";

const root = process.argv[2];
const contract = JSON.parse(readFileSync(path.join(root, "contract/route.json"), "utf8"));
const LEGACY = new Set(["matt", "matt-lite"]);

const refs = (files, re) => files.flatMap((f) => [...readFileSync(f, "utf8").matchAll(re)].map((m) => m[1]));

const schemaIds = readdirSync(path.join(root, "schemas"))
  .filter((n) => !LEGACY.has(n) && existsSync(path.join(root, "schemas", n, "schema.yaml")));

// 1. Contract routes and schema directories match one-to-one.
assert.deepEqual([...schemaIds].sort(), ["bugfix", "full", "lite", "task"], "schemas");
assert.deepEqual([...Object.keys(contract.routes)].sort(), [...schemaIds].sort(), "routes vs schemas");

for (const id of schemaIds) {
  const dir = path.join(root, "schemas", id);
  const yaml = readFileSync(path.join(dir, "schema.yaml"), "utf8");
  const ids = [...yaml.matchAll(/^\s+- id: (\S+)/gm)].map((m) => m[1]);
  const templates = readdirSync(path.join(dir, "templates"));
  const declared = [...yaml.matchAll(/^\s+template: (\S+)/gm)].map((m) => m[1]);

  // 2. Every artifact has a skill mapping; its declared template exists.
  for (const a of ids) {
    assert.ok(Object.hasOwn(contract.skills, a), `skills missing artifact ${id}/${a}`);
  }
  for (const t of declared) {
    assert.ok(templates.includes(t), `template missing for ${id}/${t}`);
  }
  // 3. Every generated `f-*` skill exists.
  for (const s of new Set(refs([path.join(dir, "schema.yaml")], /\b(f-[a-z]+)\b/g))) {
    assert.ok(existsSync(path.join(root, "skills", s, "SKILL.md")), `${id}: skill ${s} not found`);
  }
  // 4. Review artifact from the contract exists in the schema.
  assert.ok(ids.includes(contract.gates.review.artifact), `${id}: no ${contract.gates.review.artifact}`);
}

for (const [a, s] of Object.entries(contract.skills)) {
  if (s === null) continue;
  assert.ok(existsSync(path.join(root, "skills", s, "SKILL.md")), `contract skill ${a} -> ${s} not found`);
}
for (const s of contract.apply.skills ?? []) {
  assert.ok(existsSync(path.join(root, "skills", s, "SKILL.md")), `apply skill ${s} not found`);
}
for (const id of contract.gates.postApply ?? []) {
  assert.ok(Object.hasOwn(contract.skills, id), `postApply artifact ${id} has no skill mapping`);
}
assert.ok(contract.gates.archiveRequires.every((id) => Object.hasOwn(contract.skills, id)));

// 5. Extension must not hardcode schema/artifact names; it reads the contract.
const ext = ["f-stack.ts", "lib/f-stack-core.ts"].map((f) => readFileSync(path.join(root, "extensions", f), "utf8"));
for (const name of [...schemaIds, ...Object.keys(contract.skills)]) {
  for (const source of ext) {
    assert.ok(!new RegExp(`["'\`]${name}["'\`]`).test(source), `hardcoded ${name} in extension`);
  }
}
// Defaults come from the contract, not from code.
assert.ok(/postApply/.test(ext[1]), "postApply comes from the contract");
assert.ok(/maxRounds/.test(ext[0]), "review limit comes from the contract");

// 6. Legacy schemas are not installed.
const installer = readFileSync(path.join(root, "install-skills.sh"), "utf8");
for (const legacy of LEGACY) {
  assert.ok(!installer.includes(`schemas/${legacy}`), `installer still ships ${legacy}`);
}
console.log("contract ok");
JS
