/**
 * Pure helpers for the effstack Pi extension: path derivation from OpenSpec
 * state and the gate decisions. No Pi imports, so they run under plain Node.
 */

export interface ArtifactStatus {
  id: string;
  status: string;
  outputPath?: string;
  requires?: string[];
}

export interface ChangeStatus {
  changeName?: string;
  schemaName?: string;
  artifacts: ArtifactStatus[];
  applyRequires?: string[];
  isPlanningComplete?: boolean;
  isComplete?: boolean;
}

export interface TaskItem {
  id: string;
  text: string;
  checked: boolean;
}

export interface PathStep {
  id: string;
  label: string;
  done: boolean;
  hint?: string;
}

export interface RouteContract {
  version: number;
  skills: Record<string, string | null>;
  routes: Record<string, { select: string }>;
  apply: {
    requiresApproval?: boolean;
    skills?: string[];
    orchestrateWhen?: string;
    tracks?: string;
  };
  gates: {
    review?: { artifact: string; verdict: string; maxRounds: number };
    postApply?: string[];
    archiveRequires?: string[];
  };
}

export interface EffState {
  changeId?: string;
  schema?: string;
  approved?: boolean;
  verified?: boolean;
  reviewed?: boolean;
  reviewRounds?: number;
}

export function parseTasks(markdown: string): TaskItem[] {
  const items: TaskItem[] = [];
  const re = /^\s*-\s*\[( |x|X)\]\s+(.+?)\s*$/gm;
  let m: RegExpExecArray | null;
  while ((m = re.exec(markdown)) !== null) {
    items.push({ id: `task:${items.length + 1}`, text: m[2], checked: m[1].toLowerCase() === "x" });
  }
  return items;
}

export function countChecked(markdown: string): number {
  return parseTasks(markdown).filter((t) => t.checked).length;
}

/**
 * Artifacts required before Apply: transitive prerequisites of applyRequires.
 * Without applyRequires, falls back to "everything except post-apply artifacts"
 * from the contract. Without a contract, every artifact is pre-apply.
 */
export function preApplyIds(
  artifacts: ArtifactStatus[],
  applyRequires: string[] | undefined,
  contract?: RouteContract,
): Set<string> {
  const pre = new Set<string>();
  if (!applyRequires || applyRequires.length === 0) {
    const post = new Set(contract?.gates.postApply ?? []);
    for (const a of artifacts) if (!post.has(a.id)) pre.add(a.id);
    return pre;
  }
  const byId = new Map(artifacts.map((a) => [a.id, a]));
  const stack = [...applyRequires];
  while (stack.length) {
    const id = stack.pop();
    if (!id || pre.has(id)) continue;
    pre.add(id);
    const a = byId.get(id);
    if (a?.requires) stack.push(...a.requires);
  }
  return pre;
}

/** Post-apply review artifact named by the contract, if present in the schema. */
export function reviewArtifact(
  artifacts: ArtifactStatus[],
  preApply: Set<string>,
  contract?: RouteContract,
): ArtifactStatus | undefined {
  const id = contract?.gates.review?.artifact;
  if (id) return artifacts.find((a) => a.id === id && !preApply.has(a.id));
  return artifacts.find((a) => !preApply.has(a.id) && /review/i.test(a.id));
}

export function hasApprovedVerdict(content: string, contract?: RouteContract): boolean {
  const source = contract?.gates.review?.verdict ?? "^\\s*Verdict:\\s*APPROVED\\b";
  return new RegExp(source, "im").test(content);
}

export function reviewMaxRounds(contract?: RouteContract): number {
  return contract?.gates.review?.maxRounds ?? 3;
}

export function buildPath(
  status: ChangeStatus,
  tasks: TaskItem[],
  state: EffState,
  contract?: RouteContract,
): PathStep[] {
  const steps: PathStep[] = [];
  const artifacts = status.artifacts ?? [];
  const pre = preApplyIds(artifacts, status.applyRequires, contract);
  const post = artifacts.filter((a) => !pre.has(a.id));
  const review = reviewArtifact(artifacts, pre, contract);

  const artifactStep = (artifact: ArtifactStatus): PathStep => ({
    id: `artifact:${artifact.id}`,
    label: `артефакт ${artifact.id}`,
    done: artifact.status === "done",
    hint: `openspec instructions ${artifact.id} --change ${state.changeId} --json`,
  });

  for (const artifact of artifacts) {
    if (pre.has(artifact.id)) steps.push(artifactStep(artifact));
  }

  const allTasksDone = tasks.length > 0 && tasks.every((t) => t.checked);
  steps.push({
    id: "apply",
    label: state.approved
      ? "Apply: реализация по tasks.md"
      : "Apply: ждёт разрешения (/eff apply)",
    done: Boolean(state.approved) && allTasksDone,
  });
  for (const task of tasks) {
    steps.push({ id: task.id, label: task.text, done: task.checked });
  }
  steps.push({
    id: "verify",
    label: "Verify: подтвердить критерии (f-verify, затем eff_done)",
    done: Boolean(state.verified),
  });
  if (!review) {
    steps.push({
      id: "review",
      label: `Review: независимая проверка (раунд ${state.reviewRounds ?? 0} из ${reviewMaxRounds(contract)})`,
      done: Boolean(state.reviewed),
    });
  }
  for (const artifact of post) steps.push(artifactStep(artifact));

  const allDone = steps.every((s) => s.done);
  steps.push({ id: "finish", label: "Finish: публикация f-pr и сбор f-retro", done: allDone && steps.length > 0 });
  return steps;
}

export function currentStep(steps: PathStep[]): PathStep | undefined {
  return steps.find((s) => !s.done);
}

/** Path relative to the project root, POSIX separators. */
export function relativePath(cwd: string, filePath: string): string {
  const prefix = cwd.endsWith("/") ? cwd : `${cwd}/`;
  const normalized = filePath.replace(/\\/g, "/");
  if (normalized.startsWith(prefix)) return normalized.slice(prefix.length);
  return normalized.replace(/^\.\//, "");
}

export function insideChange(relPath: string, changeId: string): boolean {
  const p = relPath.replace(/\\/g, "/").replace(/^\.?\//, "");
  return p.startsWith(`openspec/changes/${changeId}/`);
}

const MUTATING_PATTERNS = [
  /\brm\b/i,
  /\brmdir\b/i,
  /\bmv\b/i,
  /\bcp\b/i,
  /\btouch\b/i,
  /\bmkdir\b/i,
  /\btee\b/i,
  /\btruncate\b/i,
  /\bdd\b/i,
  /\bsed\s+-i/i,
  /\bperl\s+-i/i,
  /(^|[^<])>(?!>)/,
  />>/,
  /\b(npm|yarn|pnpm|pip|pipx|brew|apt(-get)?)\s+(install|uninstall|add|remove|update|upgrade|ci|link|publish)/i,
  /\bgit\s+(add|commit|push|pull|merge|rebase|reset|checkout|switch|branch\s+-[dD]|stash|cherry-pick|revert|tag|init|clone|apply|clean)/i,
  /\bsudo\b/i,
  /\bchmod\b/i,
  /\bchown\b/i,
];

export function isMutatingCommand(command: string): boolean {
  return MUTATING_PATTERNS.some((re) => re.test(command));
}

export function isArchiveCommand(command: string): boolean {
  return /(^|[^a-z-])openspec\s+archive\b/i.test(command);
}

export interface ArchiveOptions {
  applyRequires?: string[];
  /** Whether the post-apply review artifact carries an approved verdict. */
  reviewApproved?: boolean;
  contract?: RouteContract;
}

/** Reason the change may not be archived yet, or undefined when allowed. */
export function archiveBlocker(
  state: EffState,
  tasks: TaskItem[],
  artifacts: ArtifactStatus[],
  options: ArchiveOptions = {},
): string | undefined {
  if (!state.approved) return "нет разрешения Apply (/eff apply)";
  if (tasks.length === 0) return "в tasks.md нет задач";
  if (!tasks.every((t) => t.checked)) return "не все задачи tasks.md отмечены";
  if (!state.verified) return "не зафиксирован результат verify (eff_done step=verify)";
  const pre = preApplyIds(artifacts, options.applyRequires, options.contract);
  const review = reviewArtifact(artifacts, pre, options.contract);
  if (review) {
    if (!options.reviewApproved) return `в ${review.id} нужен вердикт APPROVED`;
  } else if (!state.reviewed) {
    return "нет одобренного ревью (eff_done step=review verdict=approved)";
  }
  for (const artifact of artifacts) {
    if (!pre.has(artifact.id) && artifact.status !== "done") {
      return `артефакт ${artifact.id} не записан`;
    }
  }
  return undefined;
}

/** True when new text checks more boxes than old text. */
export function addsCheckedBox(oldText: string, newText: string): boolean {
  return countChecked(newText) > countChecked(oldText);
}
