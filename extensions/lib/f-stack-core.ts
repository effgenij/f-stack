/**
 * Pure helpers for the f-stack Pi extension: path derivation from OpenSpec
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
  /** Stable key from the task number ("1.1", "1") or "#N" when the line has no number. */
  key: string;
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
    publish?: PublishAction[];
  };
}

export type PublishAction = "commit" | "push" | "mr" | "merge" | "archive" | "tracker";

export const DEFAULT_PUBLISH_ACTIONS: PublishAction[] = [
  "commit",
  "push",
  "mr",
  "merge",
  "archive",
  "tracker",
];

export interface TaskEvidence {
  verified?: { version?: string; summary: string };
  review?: { verdict: "approved" | "changes_requested"; round: number; summary: string };
}

export interface FStackState {
  changeId?: string;
  schema?: string;
  approved?: boolean;
  verified?: boolean;
  reviewed?: boolean;
  reviewRounds?: number;
  /** Per-task verify/review evidence, keyed like TaskItem.key. */
  taskEvidence?: Record<string, TaskEvidence>;
  /** Explicit user permissions for publishing actions (/f-stack permit). */
  permissions?: Partial<Record<PublishAction, true>>;
}

export function parseTasks(markdown: string): TaskItem[] {
  const items: TaskItem[] = [];
  const re = /^\s*-\s*\[( |x|X)\]\s+(.+?)\s*$/gm;
  for (;;) {
    const m = re.exec(markdown);
    if (m === null) break;
    const text = m[2];
    const numbered = /^(\d+(?:\.\d+)*)\.?\s+/.exec(text);
    const index = items.length + 1;
    items.push({
      id: `task:${index}`,
      key: numbered ? numbered[1] : `#${index}`,
      text,
      checked: m[1].toLowerCase() === "x",
    });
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
  state: FStackState,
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
      : "Apply: ждёт разрешения (/f-stack apply)",
    done: Boolean(state.approved) && allTasksDone,
  });
  for (const task of tasks) {
    steps.push({ id: task.id, label: task.text, done: task.checked });
  }
  steps.push({
    id: "verify",
    label: "Verify: подтвердить критерии (f-verify, затем f_done)",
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
  state: FStackState,
  tasks: TaskItem[],
  artifacts: ArtifactStatus[],
  options: ArchiveOptions = {},
): string | undefined {
  if (!state.approved) return "нет разрешения Apply (/f-stack apply)";
  if (tasks.length === 0) return "в tasks.md нет задач";
  if (!tasks.every((t) => t.checked)) return "не все задачи tasks.md отмечены";
  if (!state.verified) return "не зафиксирован результат verify (f_done step=verify)";
  const pre = preApplyIds(artifacts, options.applyRequires, options.contract);
  const review = reviewArtifact(artifacts, pre, options.contract);
  if (review) {
    if (!options.reviewApproved) return `в ${review.id} нужен вердикт APPROVED`;
  } else if (!state.reviewed) {
    return "нет одобренного ревью (f_done step=review verdict=approved)";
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

/** Tasks newly checked in newText compared with oldText, matched by key. */
export function newlyCheckedTasks(oldText: string, newText: string): TaskItem[] {
  const before = new Map(parseTasks(oldText).map((task) => [task.key, task.checked]));
  return parseTasks(newText).filter((task) => task.checked && !before.get(task.key));
}

/**
 * Blocker for newly checked boxes: per-task evidence always, except legacy sessions
 * (no taskEvidence at all) on a single-task change, where the old global flags apply.
 */
export function checkboxGateBlocker(
  state: FStackState,
  newly: TaskItem[],
  allTasks: TaskItem[],
  contract: RouteContract | undefined,
  legacyApproved: boolean,
): string | undefined {
  if (newly.length === 0) return undefined;
  const hasEvidence = Object.keys(state.taskEvidence ?? {}).length > 0;
  const legacy = !hasEvidence && allTasks.length <= 1;
  if (legacy) {
    if (!state.verified) return "отмечать задачи можно только после f_done step=verify";
    if (!legacyApproved) return "отмечать задачи выполненными можно только после одобренного f_done step=review";
    return undefined;
  }
  for (const task of newly) {
    const blocker = taskCheckBlocker(state, task, contract);
    if (blocker) return blocker;
  }
  return undefined;
}

/** Why a task may not be checked off yet, or undefined when its evidence is complete. */
export function taskCheckBlocker(
  state: FStackState,
  task: TaskItem,
  contract?: RouteContract,
): string | undefined {
  const evidence = state.taskEvidence?.[task.key];
  if (!evidence) return `отмечать задачу ${task.key} можно только после f_done step=verify и step=review с task=${task.key} (доказательств задачи нет)`;
  if (!evidence.verified) return `отмечать задачу ${task.key} можно только после f_done step=verify task=${task.key}`;
  if (!evidence.review || evidence.review.verdict !== "approved") return `отмечать задачу ${task.key} можно только после одобренного f_done step=review task=${task.key} verdict=approved`;
  if (evidence.review.round > reviewMaxRounds(contract)) return `у задачи ${task.key} исчерпан лимит раундов ревью`;
  return undefined;
}

const PUBLISH_PATTERNS: Record<PublishAction, RegExp[]> = {
  archive: [/(^|[^a-z-])openspec\s+archive\b/i],
  commit: [/\bgit(?:\s+(?:-[cC]\s+\S+|-[A-Za-z]|--[a-z][a-z-]*(?:=\S+)?))*\s+commit(?![\w-])/i],
  push: [/\bgit(?:\s+(?:-[cC]\s+\S+|-[A-Za-z]|--[a-z][a-z-]*(?:=\S+)?))*\s+push(?![\w-])/i],
  mr: [/\bgh\s+pr\s+create\b/i, /\bglab\s+mr\s+create\b/i],
  merge: [
    /\bgit(?:\s+(?:-[cC]\s+\S+|-[A-Za-z]|--[a-z][a-z-]*(?:=\S+)?))*\s+merge(?![\w-])/i,
    /\bgh\s+pr\s+merge\b/i,
    /\bglab\s+mr\s+merge\b/i,
  ],
  tracker: [
    /\bredmine\b[^|;&]*\b(create|update|close|delete|comment|log)\b/i,
    /\bgh\s+issue\s+(create|comment|close|edit|delete)\b/i,
    /\bglab\s+issue\s+(create|comment|close|edit|delete)\b/i,
  ],
};

/** Publishing actions present in a shell command, in contract order. */
export function publishActions(command: string, contract?: RouteContract): PublishAction[] {
  const configured = contract?.gates.publish;
  const actions = configured ?? DEFAULT_PUBLISH_ACTIONS;
  return actions.filter((action) => (PUBLISH_PATTERNS[action] ?? []).some((re) => re.test(command)));
}

/** First publishing action in the command, if any. */
export function publishAction(command: string, contract?: RouteContract): PublishAction | undefined {
  return publishActions(command, contract)[0];
}

/** Publishing actions without a recorded permission. */
export function missingPermissions(
  state: FStackState,
  command: string,
  contract?: RouteContract,
): PublishAction[] {
  return publishActions(command, contract).filter((action) => !state.permissions?.[action]);
}
