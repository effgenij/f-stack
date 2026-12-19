#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Pure path/gating logic runs under plain Node.
node --input-type=module - "$root/extensions/lib/f-stack-core.ts" "$root/contract/route.json" <<'JS'
import assert from "node:assert/strict";
const core = await import(process.argv[2]);

const tasks = core.parseTasks("# Tasks\n\n- [ ] 1.1 first\n- [x] 1.2 second\n");
assert.equal(tasks.length, 2);
assert.equal(tasks[1].checked, true);
assert.equal(core.countChecked("- [ ] a\n- [x] b\n"), 1);
assert.equal(core.addsCheckedBox("- [ ] a", "- [x] a"), true);
assert.equal(core.addsCheckedBox("- [x] a", "- [x] a"), false);

const contract = JSON.parse((await import("node:fs")).readFileSync(process.argv[3], "utf8"));
const status = {
  applyRequires: ["tasks"],
  schemaName: "bugfix",
  artifacts: [
    { id: "proposal", status: "done" },
    { id: "specs", status: "done", requires: ["proposal"] },
    { id: "tasks", status: "done", requires: ["specs"], outputPath: "tasks.md" },
    { id: "code-review", status: "ready", requires: ["tasks"], outputPath: "code-review.md" },
  ],
};
const state = { changeId: "fix", schema: "bugfix", approved: false };
const steps = core.buildPath(status, tasks, state, contract);
assert.deepEqual(steps.map((s) => s.id), [
  "artifact:proposal", "artifact:specs", "artifact:tasks", "apply", "task:1", "task:2",
  "verify", "artifact:code-review", "finish",
]);
assert.equal(core.currentStep(steps).id, "apply");
assert.match(core.currentStep(steps).label, /\/f-stack apply/);

assert.equal(core.insideChange("openspec/changes/fix/proposal.md", "fix"), true);
assert.equal(core.insideChange("src/app.ts", "fix"), false);
assert.equal(core.relativePath("/repo", "/repo/openspec/changes/fix/tasks.md"), "openspec/changes/fix/tasks.md");
assert.equal(core.isMutatingCommand("git status"), false);
assert.equal(core.isMutatingCommand("echo x > src/a"), true);
assert.equal(core.isArchiveCommand("openspec archive fix --yes"), true);

const checkedTasks = core.parseTasks("- [x] 1.1 done\n");
assert.equal(checkedTasks[0].key, "1.1");
const plainTasks = core.parseTasks("- [ ] first\n- [x] second\n");
assert.deepEqual(plainTasks.map((t) => t.key), ["#1", "#2"]);
assert.equal(core.addsCheckedBox("- [ ] 1.1 a\n- [ ] 1.2 b", "- [x] 1.1 a\n- [ ] 1.2 b"), true);
assert.deepEqual(core.newlyCheckedTasks("- [ ] 1.1 a\n- [ ] 1.2 b", "- [x] 1.1 a\n- [ ] 1.2 b").map((t) => t.key), ["1.1"]);
assert.equal(core.newlyCheckedTasks("- [x] 1.1 a", "- [x] 1.1 a").length, 0);

// Per-task checkbox gate: no evidence, verify only, changes requested, approved.
const gateContract = JSON.parse((await import("node:fs")).readFileSync(process.argv[3], "utf8"));
const gateTask = { id: "task:1", key: "1.1", text: "1.1 do it", checked: false };
assert.match(core.taskCheckBlocker({ taskEvidence: {} }, gateTask, gateContract), /доказательств задачи нет/);
assert.match(core.taskCheckBlocker({ taskEvidence: { "1.1": { verified: { summary: "ok" } } } }, gateTask, gateContract), /step=review/);
assert.match(
  core.taskCheckBlocker({ taskEvidence: { "1.1": { review: { verdict: "changes_requested", round: 1, summary: "no" } } } }, gateTask, gateContract),
  /step=verify/,
);
assert.equal(
  core.taskCheckBlocker({ taskEvidence: { "1.1": { verified: { summary: "ok" }, review: { verdict: "approved", round: 1, summary: "ok" } } } }, gateTask, gateContract),
  undefined,
);
assert.match(
  core.taskCheckBlocker({ taskEvidence: { "1.1": { verified: { summary: "ok" }, review: { verdict: "approved", round: 4, summary: "ok" } } } }, gateTask, gateContract),
  /лимит раундов/,
);
// Gate: per-task evidence on multi-task changes, never the global flag.
const twoTasks = core.parseTasks("- [ ] 1.1 first\n- [ ] 1.2 second\n");
assert.match(
  core.checkboxGateBlocker({ verified: true, reviewed: true }, [twoTasks[1]], twoTasks, gateContract, true),
  /доказательств задачи нет/,
);
assert.equal(
  core.checkboxGateBlocker({ taskEvidence: { "1.2": { verified: { summary: "ok" }, review: { verdict: "approved", round: 1, summary: "ok" } } } }, [twoTasks[1]], twoTasks, gateContract, false),
  undefined,
);
assert.match(
  core.checkboxGateBlocker({ taskEvidence: {} }, [twoTasks[1]], twoTasks, gateContract, false),
  /доказательств задачи нет/,
);
// Single-task legacy session still uses the global flags until evidence exists.
const oneTask = core.parseTasks("- [ ] 1.1 only\n");
assert.equal(core.checkboxGateBlocker({ verified: true, reviewed: true }, [oneTask[0]], oneTask, gateContract, true), undefined);
assert.match(core.checkboxGateBlocker({ verified: false }, [oneTask[0]], oneTask, gateContract, false), /verify/);
// Net-zero edits still surface the newly checked task.
assert.deepEqual(core.newlyCheckedTasks("- [x] 1.1 a\n- [ ] 1.2 b", "- [ ] 1.1 a\n- [x] 1.2 b").map((t) => t.key), ["1.2"]);
assert.deepEqual(core.newlyCheckedTasks("- [ ] 1.1 a", "- [x] 1.1 a").map((t) => t.key), ["1.1"]);

// Publish actions and permissions.
assert.equal(core.publishAction("git commit -m x"), "commit");
assert.equal(core.publishAction("git -C . commit -m x"), "commit");
assert.equal(core.publishAction("git -c user.name=x commit -m x"), "commit");
assert.equal(core.publishAction("git --no-pager commit -m x"), "commit");
assert.equal(core.publishAction("git push origin main"), "push");
assert.equal(core.publishAction("git --git-dir=/tmp/repo push"), "push");
assert.equal(core.publishAction("gh pr create --fill"), "mr");
assert.equal(core.publishAction("glab mr create --yes"), "mr");
assert.equal(core.publishAction("git merge feature"), "merge");
assert.equal(core.publishAction("git merge-base main HEAD"), undefined);
assert.equal(core.publishAction("git commit-tree abc"), undefined);
assert.equal(core.publishAction("git push-lfs foo"), undefined);
assert.equal(core.publishAction("openspec archive fix --yes"), "archive");
assert.equal(core.publishAction("redmine issue close 12"), "tracker");
assert.equal(core.publishAction("redmine issue list"), undefined);
assert.equal(core.publishAction("git status"), undefined);
assert.deepEqual(core.missingPermissions({}, "git commit -m x && git push"), ["commit", "push"]);
assert.deepEqual(core.missingPermissions({ permissions: { commit: true } }, "git commit -m x && git push"), ["push"]);
assert.deepEqual(core.missingPermissions({ permissions: { commit: true, push: true } }, "git commit -m x && git push"), []);

assert.match(core.archiveBlocker(state, checkedTasks, status.artifacts, { applyRequires: status.applyRequires, contract }), /\/f-stack apply/);
const applied = { ...state, approved: true };
assert.match(core.archiveBlocker(applied, checkedTasks, status.artifacts, { applyRequires: status.applyRequires, contract }), /verify/);
const verified = { ...applied, verified: true };
assert.match(core.archiveBlocker(verified, checkedTasks, status.artifacts, { applyRequires: status.applyRequires, contract }), /code-review/);
const reviewed = status.artifacts.map((a) => (a.id === "code-review" ? { ...a, status: "done" } : a));
assert.equal(
  core.archiveBlocker(verified, checkedTasks, reviewed, {
    applyRequires: status.applyRequires,
    reviewApproved: true,
    contract,
  }),
  undefined,
);

// deep: post-apply code-review is the review artifact.
const deep = {
  schemaName: "deep",
  applyRequires: ["tasks"],
  artifacts: [
    { id: "proposal", status: "done", requires: [] },
    { id: "specs", status: "done", requires: ["proposal"] },
    { id: "design", status: "done", requires: ["proposal", "specs"] },
    { id: "plan", status: "done", requires: ["design"] },
    { id: "plan-review", status: "done", requires: ["specs", "design", "plan"] },
    { id: "tasks", status: "done", requires: ["plan-review", "plan"], outputPath: "tasks.md" },
    { id: "code-review", status: "ready", requires: ["tasks"], outputPath: "code-review.md" },
  ],
};
const deepPre = core.preApplyIds(deep.artifacts, deep.applyRequires, contract);
assert.equal(deepPre.has("plan-review"), true);
assert.equal(deepPre.has("tasks"), true);
assert.equal(deepPre.has("code-review"), false);
assert.equal(core.reviewArtifact(deep.artifacts, deepPre, contract).id, "code-review");
const deepSteps = core.buildPath(deep, tasks, state, contract);
assert.equal(deepSteps.some((s) => s.id === "review"), false);
assert.deepEqual(
  deepSteps.filter((s) => ["artifact:code-review"].includes(s.id)).map((s) => s.id),
  ["artifact:code-review"],
);
assert.equal(core.hasApprovedVerdict("Verdict: CHANGES_REQUESTED"), false);
assert.equal(core.hasApprovedVerdict("## Verdict\n\nVerdict: APPROVED"), true);
const deepReviewedTasks = core.parseTasks("- [x] 1.1 done\n");
assert.match(
  core.archiveBlocker({ ...state, approved: true, verified: true }, deepReviewedTasks, deep.artifacts, { applyRequires: deep.applyRequires, contract }),
  /code-review/,
);
const deepDone = deep.artifacts.map((a) => (a.id === "code-review" ? { ...a, status: "done" } : a));
assert.equal(
  core.archiveBlocker({ ...state, approved: true, verified: true }, deepReviewedTasks, deepDone, {
    applyRequires: deep.applyRequires,
    reviewApproved: true,
    contract,
  }),
  undefined,
);
JS

# Extension installation.
mkdir -p "$tmp/project"
cd "$tmp/project"
sh "$root/install-skills.sh" . --with-extension >/dev/null
diff "$root/extensions/f-stack.ts" .pi/extensions/f-stack.ts
diff "$root/extensions/lib/f-stack-core.ts" .pi/extensions/lib/f-stack-core.ts

# Full flow against a fake Pi host when jiti is available (developer machine).
jiti_cjs=""
for candidate in "$HOME/.pi/agent/npm/node_modules/jiti/lib/jiti.cjs" \
  "$root/../node_modules/jiti/lib/jiti.cjs"; do
  [ -f "$candidate" ] && jiti_cjs=$candidate && break
done
pi_modules=""
for candidate in "$HOME/.pi/agent/install/releases/1.10.0/node_modules" \
  "$root/../node_modules"; do
  [ -d "$candidate/typebox" ] && pi_modules=$candidate && break
done
if [ -z "$jiti_cjs" ] || [ -z "$pi_modules" ]; then
  echo "extension flow skipped: jiti or typebox not found"
  exit 0
fi
openspec init --tools none --language ru --profile core --no-animation >/dev/null 2>&1
sh "$root/install-skills.sh" . --with-schemas >/dev/null
NODE_PATH="$pi_modules" node - "$jiti_cjs" "$root/extensions/f-stack.ts" "$tmp/project" <<'JS'
const assert = require("node:assert/strict");
const { execFile } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const { createJiti } = require(process.argv[2]);
const extensionPath = process.argv[3];
const project = process.argv[4];

const jiti = createJiti(path.join(project, "test.cjs"), { interopDefault: true });
const extension = jiti(extensionPath);
const factory = extension.default ?? extension;

const execFileP = (cmd, args, opts) =>
  new Promise((resolve) => {
    execFile(cmd, args, { cwd: opts.cwd }, (err, stdout, stderr) => {
      resolve({ code: err?.code ?? 0, stdout: String(stdout), stderr: String(stderr) });
    });
  });

const entries = [];
const tools = {};
const commands = {};
const handlers = {};
let selectAnswer = (items) => items[0];
let exec = execFileP;

const pi = {
  on(event, handler) { (handlers[event] ??= []).push(handler); },
  registerTool(tool) { tools[tool.name] = tool; },
  registerCommand(name, opts) { commands[name] = opts; },
  appendEntry(customType, data) { entries.push({ type: "custom", customType, data }); },
  exec(cmd, args, opts) { return exec(cmd, args, opts); },
  sendUserMessage() {},
};
factory(pi);

const ui = {
  select: async (_title, items) => selectAnswer(items),
  notify() {},
  setWidget() {},
  setStatus() {},
};
const ctx = { cwd: project, ui, sessionManager: { getBranch: () => entries } };
const runTool = (name, params) =>
  tools[name].execute("call", params, undefined, undefined, ctx);
const runToolCall = async (event) => {
  for (const handler of handlers.tool_call ?? []) {
    const outcome = await handler(event, ctx);
    if (outcome?.block) return outcome;
  }
  return {};
};
const bash = (command) => ({ type: "tool_call", toolName: "bash", input: { command } });
const write = (p, content) => ({ type: "tool_call", toolName: "write", input: { path: path.join(project, p), content } });
const edit = (p, oldText, newText) => ({
  type: "tool_call", toolName: "edit",
  input: { path: path.join(project, p), edits: [{ oldText, newText }] },
});

(async () => {
  await handlers.session_start[0]({}, ctx);

  // Publish commands are gated even before a change exists in the session.
  assert.equal((await runToolCall(bash("git commit -m x"))).block, true);

  // Entry: several options are offered; the first (recommended) is picked.
  let offered = [];
  selectAnswer = (items) => { offered = items; return items[0]; };
  const routed = await runTool("f_route", {
    changeId: "fix-export",
    task: "Экспорт падает на пустом списке",
    options: [
      { schema: "bugfix", why: "подтверждённый дефект" },
      { schema: "task", why: "если причина и так ясна" },
    ],
  });
  assert.match(routed.content[0].text, /fix-export/);
  assert.equal(offered.length, 2);
  assert.match(offered[0], /^bugfix — /);
  assert.ok(fs.existsSync(path.join(project, "openspec/changes/fix-export/.openspec.yaml")));

  // Planning phase: code writes and mutating bash are blocked.
  assert.equal((await runToolCall(write("src/app.js", "x"))).block, true);
  assert.equal((await runToolCall(bash("echo x > src/app.js"))).block, true);
  assert.equal((await runToolCall(bash("git status"))).block, undefined);
  assert.equal((await runToolCall(write("openspec/changes/fix-export/specs/export/spec.md", "# spec"))).block, undefined);

  // Write planning artifacts for real.
  const dir = path.join(project, "openspec/changes/fix-export");
  fs.writeFileSync(path.join(dir, "proposal.md"), "# Proposal\n");
  fs.mkdirSync(path.join(dir, "specs/export"), { recursive: true });
  fs.writeFileSync(path.join(dir, "specs/export/spec.md"),
    "## ADDED Requirements\n\n### Requirement: Empty export\n\nThe exporter SHALL write only the header row.\n\n#### Scenario: Empty list\n\n- **WHEN** the list is empty\n- **THEN** only the header row is written\n");
  fs.writeFileSync(path.join(dir, "tasks.md"), "## 1. Fix\n- [ ] 1.1 Failing export test and minimal fix\n");

  // Apply requires the user command.
  await commands["f-stack"].handler("apply", ctx);
  assert.equal((await runToolCall(write("src/app.js", "fixed"))).block, undefined);

  // Checking off a task before verify+review is blocked.
  const check = await runToolCall(edit("openspec/changes/fix-export/tasks.md", "- [ ] 1.1", "- [x] 1.1"));
  assert.equal(check.block, true);
  assert.match(check.reason, /verify/);

  // Archive is blocked until everything is recorded.
  assert.equal((await runToolCall(bash("openspec archive fix-export --yes"))).block, true);

  // Verify, then review rounds up to three.
  const verified = await runTool("f_done", { step: "verify", summary: "RED then GREEN, original scenario passed" });
  assert.match(verified.content[0].text, /Verify записан/);
  const round1 = await runTool("f_done", { step: "review", summary: "fix needed", verdict: "changes_requested" });
  assert.match(round1.content[0].text, /раунд 1\/3/);
  await runTool("f_done", { step: "verify", summary: "re-run after fix" });
  const round2 = await runTool("f_done", { step: "review", summary: "ok", verdict: "approved" });
  assert.match(round2.content[0].text, /раунд 2\/3/);

  // After a per-task approved review the task may be checked (final code-review is still required for archive).
  assert.equal((await runToolCall(edit("openspec/changes/fix-export/tasks.md", "- [ ] 1.1", "- [x] 1.1"))).block, undefined);
  fs.writeFileSync(path.join(dir, "code-review.md"), "## Verdict\n\nVerdict: APPROVED\n");
  fs.writeFileSync(path.join(dir, "tasks.md"), "## 1. Fix\n- [x] 1.1 Failing export test and minimal fix\n");

  // Publish commands need a recorded permission; /f-stack permit records it.
  const commitBlocked = await runToolCall(bash("git commit -m x"));
  assert.equal(commitBlocked.block, true);
  assert.match(commitBlocked.reason, /\/f-stack permit commit/);
  await commands["f-stack"].handler("permit commit arch", ctx);
  assert.equal((await runToolCall(bash("git commit -m x"))).block, true);
  await commands["f-stack"].handler("permit commit,push,mr,merge,archive", ctx);
  assert.equal((await runToolCall(bash("git commit -m x"))).block, undefined);
  const archiveWithoutPermit = await runTool("f_status", {});
  assert.match(archiveWithoutPermit.content[0].text, /Разрешения публикации: commit, push, mr, merge, archive/);

  // Archive is allowed once the change has its code-review artifact and the permit.
  assert.equal((await runToolCall(bash("openspec archive fix-export --yes"))).block, undefined);

  const status = await runTool("f_status", {});
  assert.match(status.content[0].text, /fix-export/);

  // The fourth review round is refused (per-task round limit).
  const entry = { customType: "f-stack-state", type: "custom", data: {
    changeId: "fix-export", schema: "bugfix", approved: true, verified: true,
    reviewed: false, reviewRounds: 3,
    taskEvidence: { "1.1": { review: { verdict: "changes_requested", round: 3, summary: "no" } } },
  } };
  entries.push(entry);
  const fourth = await runTool("f_done", { step: "review", summary: "again", verdict: "approved" });
  assert.match(fourth.content[0].text, /Лимит 3 раундов ревью/);

  console.log("extension flow ok");
})().catch((err) => { console.error(err); process.exit(1); });
JS
