/**
 * effstack extension: routes a task to an OpenSpec schema and gates the path.
 *
 * Entry:  /eff <task>  -> the agent runs the short grill and calls eff_route,
 *         which offers schema options (task / lite / full / bugfix) to pick.
 * Path:   artifacts from the schema, then Apply, tasks.md items, Verify,
 *         Review (up to 3 rounds), Finish.
 * Gates:  code edits are blocked until the user runs /eff apply; checking off
 *         tasks or archiving requires recorded verify and approved review.
 * State:  OpenSpec owns the change; the extension stores only session flags
 *         (approved, verified, reviewed, reviewRounds).
 */

import { readFile } from "node:fs/promises";
import * as path from "node:path";
import { fileURLToPath } from "node:url";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import {
  addsCheckedBox,
  archiveBlocker,
  buildPath,
  currentStep,
  hasApprovedVerdict,
  insideChange,
  isArchiveCommand,
  isMutatingCommand,
  parseTasks,
  preApplyIds,
  relativePath,
  reviewArtifact,
  reviewMaxRounds,
  type ChangeStatus,
  type EffState,
  type PathStep,
  type RouteContract,
} from "./effstack-core.ts";

const STATE_TYPE = "effstack-state";
const WIDGET_KEY = "effstack";
const STATUS_KEY = "effstack";
/** Route options for the entry prompt, derived from the contract. */
function schemaHelp(contract: RouteContract): string {
  return Object.entries(contract.routes)
    .map(([name, route]) => `- ${name} — ${route.select}`)
    .join("\n");
}

/** Contract installed next to the extension, or in the project. */
async function loadContract(cwd: string): Promise<RouteContract | undefined> {
  const here = path.dirname(fileURLToPath(import.meta.url));
  const candidates = [
    path.join(here, "effstack-route.json"),
    path.join(cwd, ".effstack/route.json"),
    path.join(cwd, "contract/route.json"),
  ];
  for (const candidate of candidates) {
    try {
      return JSON.parse(await readFile(candidate, "utf8")) as RouteContract;
    } catch {
      continue;
    }
  }
  return undefined;
}

export default function effstackExtension(pi: ExtensionAPI) {
  let state: EffState = {};
  let contract: RouteContract | undefined;

  function reconstruct(ctx: ExtensionContext): EffState {
    let next: EffState = {};
    for (const entry of ctx.sessionManager.getBranch()) {
      if (entry.type === "custom" && entry.customType === STATE_TYPE) {
        next = { ...(entry.data as EffState) };
      }
    }
    return next;
  }

  function persist() {
    pi.appendEntry(STATE_TYPE, state);
  }

  async function contractFor(ctx: ExtensionContext): Promise<RouteContract | undefined> {
    if (!contract) contract = await loadContract(ctx.cwd);
    return contract;
  }

  async function readStatus(cwd: string, changeId: string): Promise<ChangeStatus | undefined> {
    const r = await pi.exec("openspec", ["status", "--change", changeId, "--json"], { cwd });
    if (r.code !== 0) return undefined;
    try {
      return JSON.parse(r.stdout) as ChangeStatus;
    } catch {
      return undefined;
    }
  }

  async function readTasks(cwd: string, changeId: string): Promise<string> {
    try {
      return await readFile(path.join(cwd, "openspec/changes", changeId, "tasks.md"), "utf8");
    } catch {
      return "";
    }
  }

  /** Whether the schema has a post-apply review artifact and its verdict. */
  async function reviewVerdict(
    ctx: ExtensionContext,
    changeId: string,
  ): Promise<{ hasReviewArtifact: boolean; approved: boolean }> {
    const c = await contractFor(ctx);
    const status = await readStatus(ctx.cwd, changeId);
    const artifacts = status?.artifacts ?? [];
    const pre = preApplyIds(artifacts, status?.applyRequires, c);
    const review = reviewArtifact(artifacts, pre, c);
    if (!review) return { hasReviewArtifact: false, approved: false };
    let content = "";
    if (review.outputPath) {
      try {
        content = await readFile(
          path.join(ctx.cwd, "openspec/changes", changeId, review.outputPath),
          "utf8",
        );
      } catch {
        content = "";
      }
    }
    return { hasReviewArtifact: true, approved: hasApprovedVerdict(content, c) };
  }

  async function snapshot(ctx: ExtensionContext) {
    if (!state.changeId) return undefined;
    const status = await readStatus(ctx.cwd, state.changeId);
    if (!status) return undefined;
    const tasks = parseTasks(await readTasks(ctx.cwd, state.changeId));
    const steps = buildPath(status, tasks, state, await contractFor(ctx));
    return { status, tasks, steps };
  }

  async function refreshWidget(ctx: ExtensionContext) {
    const snap = await snapshot(ctx);
    if (!snap) {
      ctx.ui.setWidget(WIDGET_KEY, undefined);
      ctx.ui.setStatus(STATUS_KEY, undefined);
      return;
    }
    const done = snap.steps.filter((s) => s.done).length;
    const lines = [
      `effstack · ${state.changeId} (${state.schema ?? snap.status.schemaName}) ${done}/${snap.steps.length}`,
      ...snap.steps.map((s) => `${s.done ? "☑" : "☐"} ${s.label}`),
    ];
    ctx.ui.setWidget(WIDGET_KEY, lines);
    ctx.ui.setStatus(STATUS_KEY, `eff ${state.changeId} ${done}/${snap.steps.length}`);
  }

  function renderSteps(steps: PathStep[]): string {
    return steps.map((s) => `${s.done ? "[x]" : "[ ]"} ${s.label}`).join("\n");
  }

  async function statusText(ctx: ExtensionContext): Promise<string> {
    const snap = await snapshot(ctx);
    if (!snap) return "Активного change effstack нет. Начни: /eff <задача>";
    const step = currentStep(snap.steps);
    const phase = state.approved ? "apply" : "planning";
    const lines = [
      `Change: ${state.changeId} (схема ${state.schema ?? snap.status.schemaName}, фаза ${phase})`,
      "Путь:",
      renderSteps(snap.steps),
    ];
    if (step) {
      lines.push(`Сейчас: ${step.label}`);
      if (step.hint) lines.push(`Инструкция: ${step.hint}`);
      if (step.id === "apply" && !state.approved) {
        lines.push("Жди явного разрешения: пользователь выполняет /eff apply. Код до этого не меняй.");
      }
      if (step.id === "verify") lines.push("После проверки вызови eff_done step=verify с фактическим результатом.");
      if (step.id === "review") {
        lines.push("После независимого ревью вызови eff_done step=review с verdict approved или changes_requested.");
      }
    } else {
      lines.push("Путь пройден.");
    }
    return lines.join("\n");
  }

  async function showStatus(ctx: ExtensionContext) {
    await refreshWidget(ctx);
    ctx.ui.notify(await statusText(ctx), "info");
  }

  function result(text: string) {
    return { content: [{ type: "text" as const, text }], details: {} };
  }

  async function listSchemas(cwd: string): Promise<string[]> {
    const r = await pi.exec("openspec", ["schemas", "--json"], { cwd });
    if (r.code !== 0) return [];
    try {
      return (JSON.parse(r.stdout) as { name: string }[]).map((s) => s.name);
    } catch {
      return [];
    }
  }

  async function entryPrompt(task: string, ctx: ExtensionContext): Promise<string> {
    const c = await contractFor(ctx);
    return [
      `Задача пользователя: ${task}`,
      "",
      "Это вход effstack. Выбери путь через OpenSpec change:",
      "1. Коротко уточни у пользователя только то, что не следует из текста задачи и фактов кода: какой наблюдаемый результат нужен, известна ли причина (для дефекта), меняется ли поведение или контракт. Если факты уже отвечают — не спрашивай.",
      "2. Вызови инструмент eff_route: changeId (kebab-case), task (краткая цель) и options — от 2 до 4 вариантов схем, рекомендуемый первым, с причиной. Доступные схемы:",
      c ? schemaHelp(c) : "- контракт route.json не найден: схемы — из openspec schemas --json",
      "3. После создания change работай строго по шагу из eff_status. Артефакты пиши по openspec instructions. Код не меняй до команды пользователя /eff apply.",
      "4. В конце: eff_done step=verify, затем eff_done step=review (verdict approved или changes_requested). Публикация — f-pr, сбор данных — f-retro --collect.",
    ].join("\n");
  }

  async function grantApply(ctx: ExtensionContext) {
    if (!state.changeId) {
      ctx.ui.notify("Нет активного change. Начни: /eff <задача>", "warning");
      return;
    }
    const snap = await snapshot(ctx);
    if (!snap) {
      ctx.ui.notify(`Change ${state.changeId} не найден в OpenSpec.`, "error");
      return;
    }
    const pre = preApplyIds(snap.status.artifacts, snap.status.applyRequires, await contractFor(ctx));
    const pending = snap.status.artifacts.filter((a) => pre.has(a.id) && a.status !== "done");
    if (pending.length > 0) {
      ctx.ui.notify(`Сначала заверши артефакты: ${pending.map((a) => a.id).join(", ")}`, "warning");
      return;
    }
    if (snap.tasks.length === 0) {
      ctx.ui.notify("В tasks.md нет задач — нечего разрешать.", "warning");
      return;
    }
    state.approved = true;
    state.verified = false;
    state.reviewed = false;
    persist();
    await refreshWidget(ctx);
    ctx.ui.notify(`Apply разрешён для ${state.changeId}. Пользователь даёт это разрешение для плана из tasks.md.`, "info");
  }

  pi.on("session_start", async (_event, ctx) => {
    state = reconstruct(ctx);
    await refreshWidget(ctx);
  });

  pi.registerCommand("eff", {
    description: "effstack: /eff <задача> — выбор схемы OpenSpec; /eff status; /eff apply",
    handler: async (args, ctx) => {
      const text = (args ?? "").trim();
      if (!text) {
        ctx.ui.notify("Использование: /eff <задача> | /eff status | /eff apply", "info");
        return;
      }
      state = reconstruct(ctx);
      if (text === "status") return showStatus(ctx);
      if (text === "apply") return grantApply(ctx);
      if (state.changeId) {
        ctx.ui.notify(`Активный change: ${state.changeId}. Продолжай его или архивируй перед новой задачей.`, "warning");
        return;
      }
      pi.sendUserMessage(await entryPrompt(text, ctx));
    },
  });

  pi.registerTool({
    name: "eff_route",
    label: "effstack route",
    description:
      "Choose an OpenSpec schema for the task and create the change. Offers the given schema options to the user and records the path for this session.",
    parameters: Type.Object({
      changeId: Type.String({ description: "kebab-case change id" }),
      task: Type.String({ description: "short task summary stored as the change goal" }),
      options: Type.Array(
        Type.Object({
          schema: Type.String({ description: "schema name installed in the project" }),
          why: Type.String({ description: "why this schema fits, in Russian" }),
        }),
        { description: "2-4 schema options, recommended first" },
      ),
    }),
    async execute(_toolCallId, params, _signal, _onUpdate, ctx) {
      state = reconstruct(ctx);
      const changeId = params.changeId.trim();
      if (!/^[a-z0-9][a-z0-9-]*$/.test(changeId)) {
        return result("changeId должен быть kebab-case (латиница, цифры, дефис).");
      }
      if (state.changeId) {
        return result(`Уже есть активный change: ${state.changeId}. Сначала заверши или заархивируй его.`);
      }
      const available = await listSchemas(ctx.cwd);
      const options = params.options.filter((o) => available.includes(o.schema));
      if (options.length === 0) {
        return result(`Нет доступных схем из предложенных. Установленные: ${available.join(", ")}`);
      }
      const labels = options.map((o) => `${o.schema} — ${o.why}`);
      let chosen = labels[0];
      if (labels.length > 1 && typeof ctx.ui.select === "function") {
        const picked = await ctx.ui.select("Схема пути OpenSpec", labels);
        if (!picked) return result("Схема не выбрана. Спроси пользователя и повтори eff_route.");
        chosen = picked;
      }
      const schema = options[labels.indexOf(chosen)].schema;
      const created = await pi.exec(
        "openspec",
        ["new", "change", changeId, "--schema", schema, "--goal", params.task.trim()],
        { cwd: ctx.cwd },
      );
      if (created.code !== 0) {
        return result(`Не удалось создать change: ${created.stderr.trim() || created.stdout.trim()}`);
      }
      state = { changeId, schema, approved: false, verified: false, reviewed: false, reviewRounds: 0 };
      persist();
      await refreshWidget(ctx);
      return result(
        [
          `Создан change ${changeId} со схемой ${schema}.`,
          "Путь (записан в TODO-виджет):",
          await statusText(ctx),
        ].join("\n"),
      );
    },
  });

  pi.registerTool({
    name: "eff_status",
    label: "effstack status",
    description:
      "Show the active effstack change, the remaining path steps and the current required step with its OpenSpec instruction command.",
    parameters: Type.Object({}),
    async execute(_toolCallId, _params, _signal, _onUpdate, ctx) {
      state = reconstruct(ctx);
      await refreshWidget(ctx);
      return result(await statusText(ctx));
    },
  });

  pi.registerTool({
    name: "eff_done",
    label: "effstack done step",
    description:
      "Record a completed path step: verify (checks actually run) or review (independent review verdict). Required before tasks may be checked off or archived.",
    parameters: Type.Object({
      step: Type.String({ description: "verify | review" }),
      summary: Type.String({ description: "actual result: commands, outcomes, findings" }),
      verdict: Type.Optional(
        Type.String({ description: "review only: approved | changes_requested" }),
      ),
    }),
    async execute(_toolCallId, params, _signal, _onUpdate, ctx) {
      state = reconstruct(ctx);
      if (!state.changeId) return result("Нет активного change effstack.");
      const step = params.step.trim();
      if (step === "verify") {
        if (!params.summary.trim()) return result("Нужен фактический результат проверки.");
        state.verified = true;
        state.reviewed = false;
        persist();
        await refreshWidget(ctx);
        return result(`Verify записан. Следующий шаг: независимое ревью, затем eff_done step=review.\n${await statusText(ctx)}`);
      }
      if (step === "review") {
        const maxRounds = reviewMaxRounds(await contractFor(ctx));
        const rounds = (state.reviewRounds ?? 0) + 1;
        if (rounds > maxRounds) {
          state.reviewRounds = state.reviewRounds ?? maxRounds;
          persist();
          return result(`Лимит ${maxRounds} раундов ревью исчерпан. Останови работу и передай вопрос человеку: исчерпанный лимит не означает одобрения.`);
        }
        const verdict = (params.verdict ?? "").trim();
        if (verdict !== "approved" && verdict !== "changes_requested") {
          return result("Для review нужен verdict: approved или changes_requested.");
        }
        if (!params.summary.trim()) return result("Нужен итог ревью с замечаниями или подтверждением.");
        state.reviewRounds = rounds;
        state.reviewed = verdict === "approved";
        if (verdict !== "approved") state.verified = false;
        persist();
        await refreshWidget(ctx);
        const next = verdict === "approved"
          ? "Ревью одобрено: можно отмечать задачи и переходить к f-pr."
          : "Ревью требует изменений: исправь, затем повтори eff_done step=verify и новый раунд ревью.";
        return result(`Review раунд ${rounds}/${maxRounds} (${verdict}). ${next}\n${await statusText(ctx)}`);
      }
      return result("step должен быть verify или review.");
    },
  });

  pi.on("tool_call", async (event, ctx) => {
    if (!state.changeId) return;
    const changeId = state.changeId;
    const changeDir = `openspec/changes/${changeId}/`;
    const tasksRel = `${changeDir}tasks.md`;

    if (event.toolName === "write" || event.toolName === "edit") {
      const rel = relativePath(ctx.cwd, event.input.path);
      if (!state.approved) {
        if (!insideChange(rel, changeId)) {
          return {
            block: true,
            reason: `effstack: до /eff apply код не меняется. Разрешены только артефакты change в ${changeDir}. Заверши планирование и попроси пользователя выполнить /eff apply.`,
          };
        }
        return;
      }
      if (rel === tasksRel) {
        const oldText = event.toolName === "write"
          ? await readTasks(ctx.cwd, changeId)
          : (event.input as { edits: { oldText: string }[] }).edits.map((e) => e.oldText).join("\n");
        const newText = event.toolName === "write"
          ? (event.input as { content: string }).content
          : (event.input as { edits: { newText: string }[] }).edits.map((e) => e.newText).join("\n");
        if (addsCheckedBox(oldText, newText)) {
          const verdict = await reviewVerdict(ctx, changeId);
          const reviewOk = verdict.hasReviewArtifact ? verdict.approved : state.reviewed;
          if (!state.verified || !reviewOk) {
            return {
              block: true,
              reason: verdict.hasReviewArtifact
                ? "effstack: отмечать задачи можно только после eff_done step=verify и вердикта APPROVED в артефакте ревью."
                : "effstack: отмечать задачи выполненными можно только после eff_done step=verify и одобренного eff_done step=review.",
            };
          }
        }
      }
      return;
    }

    if (event.toolName === "bash") {
      const command = (event.input as { command: string }).command;
      if (isArchiveCommand(command)) {
        const status = await readStatus(ctx.cwd, changeId);
        if (!status) {
          return { block: true, reason: "effstack: change не найден в OpenSpec." };
        }
        const tasks = parseTasks(await readTasks(ctx.cwd, changeId));
        const verdict = await reviewVerdict(ctx, changeId);
        const blocker = archiveBlocker(state, tasks, status.artifacts, {
          applyRequires: status.applyRequires,
          reviewApproved: verdict.approved,
          contract: await contractFor(ctx),
        });
        if (blocker) {
          return { block: true, reason: `effstack: архивировать change нельзя: ${blocker}.` };
        }
        return;
      }
      if (!state.approved && isMutatingCommand(command)) {
        return {
          block: true,
          reason:
            "effstack: до /eff apply разрешены чтение, тесты и команды OpenSpec; изменяющие команды заблокированы. Планируй артефакты change, затем пользователь выполняет /eff apply.",
        };
      }
    }
  });
}
