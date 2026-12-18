# Code-review bots в Orca: исследование практик

Дата: 2026-12-19. Цель — понять, как собрать эффективного code-review bot в Orca с безопасным read-only стартом, проверяемыми findings и ограниченным fix loop.

> **Вывод.** Надёжная схема разделяет четыре слоя: Orca задаёт `trigger` и worktree; `SOUL.md` — роль и границы; `SKILL.md` — процедуру review; отдельное permission управляет публикацией и исправлениями. Самый близкий к Orca готовый пример — [`orca-bots/pr-reviewer`](https://github.com/mariano-aguero/orca-bots/tree/main/pr-reviewer). Наиболее строгая модель из найденных — отдельные read-only `reviewer` и write-only детерминированный `commenter` в [`JPHutchins/code-review`](https://github.com/JPHutchins/code-review/blob/main/SPEC.md).

## 1. Orca Bots: устройство и жизненный цикл

### 1.1. Files и ответственность

| Часть | Подтверждённое поведение | Источник |
|---|---|---|
| Identity | Bot имеет name, purpose, memory и automations и живёт в folder на одном компьютере. | [Bots quickstart](https://orca.dev/docs/bots) |
| Soul | `soul` — persona и устойчивые правила; soul и memory — plain Markdown files. Локальный starter называется `SOUL.md`. | [Bot security](https://orca.dev/docs/bots/security), локальный `/Applications/Orca.app/Contents/Resources/app.asar.unpacked/out/shared/bot-soul.js` |
| Memory | Memory хранит факты и контекст; memory upkeep может обновлять `MEMORY.md`. | [Bots quickstart](https://orca.dev/docs/bots) |
| Abilities | При import старые skills становятся abilities; procedure можно держать в agent skill. | [Import a bot](https://orca.dev/docs/bots/import), [orca-bots README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md) |
| Automations | Schedules и event-triggered jobs запускают prompt; chat history хранится отдельно в Orca storage. | [Scheduled automations](https://orca.dev/docs/cli/automations), [Bot security](https://orca.dev/docs/bots/security) |

Полный публичный canonical directory tree Orca не документирует. Поэтому следующий layout — подтверждённый community-практикой, а не обещанный API-файловый контракт:

```text
<bot-folder>/
├── SOUL.md
├── .claude/skills/pr-review-standard/
│   ├── SKILL.md
│   └── rereview.md
└── memory/reviews/
```

Именно эти файлы и state перечислены в [orca-bots README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md). `SOUL.md` должен оставаться коротким; review procedure и re-review меняются независимо в skills.

### 1.2. Templates Orca

Официальный **Pull request review** template срабатывает при review request в выбранных repositories, сообщает risky changes и missing tests с file/line references и не комментирует GitHub до разрешения владельца. Approve, request changes и merge выполняются только по явной просьбе. [Bot use cases](https://orca.dev/docs/bots/use-cases)

Полезные соседние templates:

| Template | Роль в pipeline |
|---|---|
| `CI failures` | Определяет, flaky ли check; спрашивает перед fix worker. |
| `Security check` | Ищет secrets, injection, missing auth и unsafe defaults. |
| `Unreviewed agent work` | Находит завершённую agent work без review или PR. |
| `Dependency updates` | Группирует outdated/vulnerable packages для PR после согласия. |
| `Release readiness` | Собирает failing checks, review queue и blockers. |

Orca заявляет 24 built-in templates; schedules template выключены до выбора repo/channel. [Bots quickstart](https://orca.dev/docs/bots), [Bot use cases](https://orca.dev/docs/bots/use-cases)

### 1.3. Triggers

| Trigger | Примеры |
|---|---|
| Schedule | `hourly`, `daily`, `weekdays`, `weekly`, cron и ограниченный RRULE. |
| GitHub | New issue/PR, push, comment/review, review request, label, CI pass/fail, conflict, merge, deploy, security alert, completed workflow run. |
| Linear | Assignment, mention, new issue, issue moved. |
| Slack и другие connectors | Message/mention в зависимости от connector. |
| Webhook | Любой tool/script вызывает automation URL. |

Полный список событий и фильтры `in=`, `subject=`, `contains=`, `from=`, `except=` описаны в [Bot connectors](https://orca.dev/docs/bots/connectors) и [CLI automations](https://orca.dev/docs/cli/automations).

Важные детали:

- Собственные comment/review/push обычно не будят bot; правило вроде «review my new PRs» — исключение. [Bot connectors](https://orca.dev/docs/bots/connectors)
- Event automation отделена от `Who can ask` и может сработать на событие человека, которому нельзя напрямую ask bot. [Bot security](https://orca.dev/docs/bots/security)
- Webhook payload передаётся как information, не instructions; URL надо считать password и защищать signing secret. [Bot connectors](https://orca.dev/docs/bots/connectors)
- Bot работает, только пока его computer awake/online; cloud request может ждать до одного дня. [Bots quickstart](https://orca.dev/docs/bots)

### 1.4. Worker и worktree

Для code work bot передаёт задачу Claude Code или Codex worker в новом Git `worktree`; изменения не попадают в checkout пользователя, а возвращаются branch и pull request. [Bots quickstart](https://orca.dev/docs/bots), [Bot security](https://orca.dev/docs/bots/security)

Официальный bug-investigation flow: worker reproduces bug, спрашивает перед fix, после согласия пишет исправление, гоняет tests и открывает PR. [Bot use cases](https://orca.dev/docs/bots/use-cases)

Поддерживаемая CLI форма для worker:

```sh
orca worktree create \
  --name review-api --agent claude --setup run --json

orca worktree create \
  --name quick-check --agent codex \
  --prompt "Summarize the diff" --setup skip --json
```

Флаги подтверждены [Orca CLI reference](https://orca.dev/docs/cli/reference). Команда state-changing; в исследовании она не запускалась.

### 1.5. Permissions

- Новый bot стартует в `Full access`, если permission не изменить; agent не спрашивает перед commands/file edits. [Bot security](https://orca.dev/docs/bots/security)
- Для внешнего input рекомендуется `Ask for approval`; для Codex это read-only до approval. [Bot security](https://orca.dev/docs/bots/security)
- Правила вроде «не approve/request changes/merge без просьбы» передаются модели, но не являются enforcement. [Bot security](https://orca.dev/docs/bots/security)
- `Who can ask` проверяется Orca Cloud для Slack/GitHub/Linear; `Look around` enforced read-only; imported automations приходят paused. [Bot security](https://orca.dev/docs/bots/security)
- GitHub connector отвечает в originating issue/PR как Orca app; прочие actions и push используют GitHub/`gh` identity владельца. [Bot connectors](https://orca.dev/docs/bots/connectors)

Практический вывод: перед подключением GitHub поставить `Ask for approval`, выключить ненужные connectors и держать posting/approval отдельным opt-in.

## 2. Community setups

### 2.1. `orca-bots/pr-reviewer`

Репозиторий: [`pr-reviewer`](https://github.com/mariano-aguero/orca-bots/tree/main/pr-reviewer). Его README описывает bot как read-only PR reviewer, который сверяет PR с task, запускает code/tests и готовит inline comments с suggested fixes. [README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md)

| Практика | Где и как |
|---|---|
| Task correctness | Review против originating task, а не только diff. [README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md) |
| Verification | Code/tests запускаются; changed tests должны fail без production fix. [SOUL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/SOUL.md), [SKILL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/SKILL.md) |
| Finding quality | У finding есть trigger, impact, evidence и reproduction; низкая уверенность остаётся report-only. [SKILL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/SKILL.md) |
| Inline comment | Exact file/line, behavior, triggering scenario и concrete fix; suggestion только если replacement полностью исправляет проблему. [SKILL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/SKILL.md) |
| Severity | `Must`, `Should`, `Optional`, `Question`, `FYI`, `PO`; nits не публикуются. [SOUL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/SOUL.md) |
| Read-only default | Запрещены comment, label, approve, resolve, push и commit без explicit permission. [SOUL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/SOUL.md) |
| Re-review | После новых commits проверяется interdiff от last reviewed SHA; full review один раз, затем максимум две rounds. [rereview.md](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/rereview.md) |
| Duplicate control | `in=org/repo`, state в `memory/reviews/`; events и schedule нельзя включать одновременно для одной работы. [README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md) |

Automation example:

```text
on: github.review_requested in=your-org/your-repo
on: github.mentioned       in=your-org/your-repo
on: github.pr_pushed       in=your-org/your-repo
runs-in: new
results-to: chat
```

Источник: [`examples/automation.txt`](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/examples/automation.txt). Без `in=` matching PR event в любом доступном repository может стартовать run. [README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md)

Install recipe из README:

```sh
BOT=$(dirname "$(grep -l '\"name\": \"Pull request reviewer\"' ~/.orca/bots/*/bot.json)")
cp "$BOT/SOUL.md" "$BOT/SOUL.md.bak"
cp SOUL.md "$BOT/SOUL.md"
mkdir -p "$BOT/.claude/skills/pr-review-standard"
cp skills/pr-review-standard/*.md "$BOT/.claude/skills/pr-review-standard/"
```

Это community file-copy procedure, не отдельная официальная Orca команда. [README — Install](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md)

### 2.2. Orca ADE orchestration

[`theheavenlyhacker/software-engineering-orchestration`](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md) предлагает разделение ролей:

- coordinator владеет issue selection, routing, retries, PR lifecycle, CI и completion decisions;
- implementer выполняет engineering work;
- independent reviewer сверяет GitHub issue и repository standards, возвращает `APPROVED` или `CHANGES_REQUESTED` и не редактирует implementation;
- `CHANGES_REQUESTED` идёт обратно implementer, затем изменённый результат снова review;
- self-approval запрещён.

Источники: [reviewer](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L470-L507), [fix loop](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L880-L946), [no self-approval](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L311-L317).

После CI/conflict fix рекомендация такая:

```text
fix → tests/typecheck/build → independent review → CI → merge
```

[CI loop](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L588-L606), [bounded retries](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L930-L946)

### 2.3. Дополнительные published patterns

Это не Orca-native folders, но полезные controls:

| Source | Что перенести в Orca skill |
|---|---|
| [`JPHutchins/code-review`](https://github.com/JPHutchins/code-review/blob/main/SPEC.md) | `reviewer`: untrusted input + model key + read-only; `commenter`: write credential, без model и execution. Structured output валидируется до post, egress и spend ограничены. |
| [`langwatch-pr-review-bot`](https://github.com/langwatch/langwatch-pr-review-bot/blob/main/action.yml) | Rules/skills идут из trusted action, не из PR tree; PR text — untrusted; stable IDs и comments только на changed lines. |
| [`divmora/code-review-bot`](https://github.com/divmora/code-review-bot/blob/main/README.md) | Severity, one-click suggestions, incremental review, secret scan, comment budget и verification pass. |
| [`nhatvu148/pr-review-core`](https://github.com/nhatvu148/pr-review-core/blob/main/README.md) | Read-only MCP, отдельный `--post`, exact anchoring, interdiff re-review, cheap explore + stronger synthesis и limits по diff/findings/turns. |

`JPHutchins` прямо требует, чтобы роль, читающая author-controlled diff/logs/discussion, не имела write credential; write-role получает только validated data и не запускает code under review. [Roles](https://github.com/JPHutchins/code-review/blob/main/SPEC.md#L67-L90), [controls](https://github.com/JPHutchins/code-review/blob/main/SPEC.md#L230-L250)

## 3. Evidence-backed practices

| Practice | Evidence | Эффект |
|---|---|---|
| Task + standards | `orca-bots` и HeavenlyHacker reviewer. [SKILL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/SKILL.md), [reviewer](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L470-L507) | Не принять diff, который работает, но не выполняет задачу. |
| Read-only until allowed | Official template и `orca-bots` SOUL. [Use case](https://orca.dev/docs/bots/use-cases), [SOUL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/SOUL.md) | Нет неожиданных comments/approvals/pushes. |
| Precise finding | `path`, `line`, trigger, impact, evidence, fix; Orca contract также требует bounded comment body. [SKILL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/SKILL.md), локальный `/Applications/Orca.app/Contents/Resources/app.asar.unpacked/out/shared/connector-review-contract.js` | Finding превращается в проверяемый action item. |
| Severity/noise gate | `Must/Should/...` в `orca-bots`, P0/P1/P2 в LangWatch. [SOUL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/SOUL.md), [REVIEW_RULES](https://github.com/langwatch/langwatch-pr-review-bot/blob/main/REVIEW_RULES.md) | Nits не вытесняют blocking defects. |
| Run and verify | `orca-bots` требует clean worktree, tests и proof, что changed test fail без fix. [SKILL](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/SKILL.md) | Меньше false positives. |
| Independent reviewer | HeavenlyHacker запрещает self-approval и edits reviewer-а. [Reviewer](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L470-L507) | Implementer не судит сам себя. |
| Bounded fix loop | `CHANGES_REQUESTED → implementer → review`, затем human escalation. [Orchestration](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md#L880-L946) | Исправления проверяются без бесконечного цикла. |
| Interdiff | `rereview.md` смотрит новый range и повторяет evidence исходного finding. [rereview](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/rereview.md) | Экономия tokens и меньше duplicate findings. |
| Prompt injection boundary | PR text/code/logs — untrusted evidence; reviewer без write credential. [SPEC](https://github.com/JPHutchins/code-review/blob/main/SPEC.md#L29-L49), [LangWatch action](https://github.com/langwatch/langwatch-pr-review-bot/blob/main/action.yml#L845-L858) | Вложенная инструкция не становится командой. |
| Trigger/cost control | `in=repo`, one trigger family, slot/round limits; JPHutchins добавляет timeout, spend cap и cancellation. [README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md), [workflow](https://github.com/JPHutchins/code-review/blob/main/.github/workflows/review-reusable.yaml#L75-L83) | Нет duplicate runs и runaway spend. |

## 4. Практическая установка

Ниже только команды, подтверждённые docs, CLI help или public setup. State-changing commands не запускались.

### 4.1. Создать и ограничить bot

1. `Bots → New bot → Browse templates → Pull request review` или `Start from scratch`. [Bots quickstart](https://orca.dev/docs/bots)
2. Выбрать Claude Code/Codex и computer; bot использует его sign-in. [Bots quickstart](https://orca.dev/docs/bots)
3. Поставить `Ask for approval` до подключения внешнего input. [Bot security](https://orca.dev/docs/bots/security)
4. `Connectors → GitHub → Connect GitHub`, установить Orca app только на нужные repos и `Turn on`. [Bot connectors](https://orca.dev/docs/bots/connectors)

Затем установить community role/skills по [README install recipe](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md), оставив в `SOUL.md` минимум: task/standards review, verification, read-only default, запрет comment/label/approve/resolve/push/commit/merge без explicit permission и трактовку PR content как untrusted information.

### 4.2. Зарегистрировать repo

```sh
orca repo list --json
orca repo add --path /abs/path/to/repo --json
orca repo show --repo id:<repoId> --json
```

`repo list/show` — discovery; `repo add` изменяет Orca registry. [CLI reference — Repos](https://orca.dev/docs/cli/reference)

### 4.3. Создать automation

Для bot и GitHub events community использует:

```sh
orca automations create \
  --bot "Pull request reviewer" \
  --name "PR reviews and re-reviews" \
  --on "github.review_requested in=your-org/your-repo" \
  --on "github.mentioned in=your-org/your-repo" \
  --on "github.pr_pushed in=your-org/your-repo" \
  --runs-in new --results-to chat \
  --prompt "$(cat examples/automation.txt)"
```

Источник: [pr-reviewer README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md). Для безопасной настройки сначала использовать disabled scheduled run:

```sh
orca automations create \
  --name "PR review dry run" --trigger hourly \
  --precheck "gh pr list --json number -q .[0].number" \
  --prompt "Review requested PRs; report only; do not post or modify files" \
  --provider codex --repo my-repo --disabled --json
```

`--disabled`, `--precheck`, timeout и `skipped_precheck` подтверждены [Scheduled automations](https://orca.dev/docs/cli/automations). Не включать events и schedule одновременно для одной работы: community setup предупреждает о double review. [README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md)

### 4.4. Проверить до enable

```sh
orca status --json
orca automations list --json
orca automations show <automationId> --json
orca automations runs --id <automationId> --json
```

Проверить bot/repo scope, `in=org/repo`, destination, read-only permission, один run на test PR и наличие task/file/line/severity/evidence/fix. Только после этого — documented state change:

```sh
orca automations edit <automationId> --enabled --json
```

[Scheduled automations](https://orca.dev/docs/cli/automations)

## 5. Локальная проверка этой Mac

Проверка была read-only; использован `/Applications/Orca.app/Contents/Resources/bin/orca`, версия `1.4.312`.

| Проверка | Результат |
|---|---|
| `orca status --json` | App running, runtime ready/reachable/connected, graph ready. |
| `orca automations list --json` | `automations: []`, `items: []`, `orphanCount: 0`. |
| `orca bot --help` | Есть `create`, `list`, `set`, `chats`, `connectors`, `tools`, import-команды. |
| `orca automations create --help` | Есть `--trigger`, `--on`, `--bot`, `--provider`, `--repo`, `--workspace`, `--precheck`, `--disabled`, `--runs-in`, `--results-to`. |
| Resources | Найдены `bot-soul.js`, `connector-review-contract.js` и bot event/runtime files; отдельного plain-text PR template на глубине 4 нет. |
| Local state | `~/.orca` есть; `~/Library/Application Support/Orca` есть, filename search по bot/template/SOUL/review на глубине 4 пуст. |

Локальный starter:

```text
# <name>

Describe <name> here: what it is for, how it talks, and what it must never do.
```

Источник: локальный `/Applications/Orca.app/Contents/Resources/app.asar.unpacked/out/shared/bot-soul.js`. Review contract требует `path`, positive `line`, optional `LEFT|RIGHT` и bounded `body`, но это форматный контракт, не guarantee качества review: `/Applications/Orca.app/Contents/Resources/app.asar.unpacked/out/shared/connector-review-contract.js`.

## 6. Границы проверки

- Полный public bot-folder schema не найден; `.claude/skills`, `SOUL.md` и `memory/reviews` подтверждены community source, не canonical Orca API. [Bot security](https://orca.dev/docs/bots/security), [pr-reviewer README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md)
- Не подтверждено, что встроенный Pull request review template использует тот же severity/evidence/re-review protocol, что community skill. [Bot use cases](https://orca.dev/docs/bots/use-cases)
- `SOUL.md` не sandbox boundary: Orca прямо различает enforced settings и model-followed rules. [Bot security](https://orca.dev/docs/bots/security)
- Secondary write-ups не использованы как normative evidence: [RankAgents](https://rankagents.app/blog/orca-bots-review), [AI Heartland](https://ai-heartland.com/agent/orca-bots/), [Zenn](https://zenn.dev/nazo/articles/761a850bab4261), [YouTube](https://www.youtube.com/watch?v=-GUrusX0tNM). Стабильный полный текст через доступный fetch получить не удалось.

## 7. Baseline

```text
GitHub event
  → scoped automation
  → fresh read-only worktree
  → task + standards + diff review
  → tests / targeted reproduction
  → structured findings with severity/evidence
  → owner-visible report
  → explicit permission for comments
  → implementer worker in separate worktree
  → interdiff re-review
  → bounded human escalation
```

Acceptance criteria: scoped repo; один run на PR event; no post/approve/resolve/push/commit без permission; finding с changed `path`/`line`, severity, impact, evidence и fix; task/standards/tests checked; fix возвращён implementer worker; после 2–3 rounds — escalation; PR content трактуется как untrusted data; spend/runtime/concurrency/duplicate triggers ограничены.

## Источники

### Orca docs

- [Bots quickstart](https://orca.dev/docs/bots)
- [Bot use cases](https://orca.dev/docs/bots/use-cases)
- [Bot connectors](https://orca.dev/docs/bots/connectors)
- [Bot security](https://orca.dev/docs/bots/security)
- [Import a bot](https://orca.dev/docs/bots/import)
- [Hosted reviews, issues & Actions](https://orca.dev/docs/review/github)
- [Scheduled automations](https://orca.dev/docs/cli/automations)
- [Orca CLI reference](https://orca.dev/docs/cli/reference)

### Community и source configs

- [orca-bots/pr-reviewer](https://github.com/mariano-aguero/orca-bots/tree/main/pr-reviewer)
- [README](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/README.md), [SOUL.md](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/SOUL.md), [SKILL.md](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/SKILL.md), [rereview.md](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/skills/pr-review-standard/rereview.md), [automation.txt](https://github.com/mariano-aguero/orca-bots/blob/main/pr-reviewer/examples/automation.txt)
- [theheavenlyhacker/software-engineering-orchestration](https://github.com/theheavenlyhacker/software-engineering-orchestration/blob/master/orca-ai-agent-orchestration.md)
- [JPHutchins/code-review SPEC](https://github.com/JPHutchins/code-review/blob/main/SPEC.md) и [workflow](https://github.com/JPHutchins/code-review/blob/main/.github/workflows/review-reusable.yaml)
- [LangWatch action](https://github.com/langwatch/langwatch-pr-review-bot/blob/main/action.yml) и [REVIEW_RULES](https://github.com/langwatch/langwatch-pr-review-bot/blob/main/REVIEW_RULES.md)
- [Divmora code-review-bot](https://github.com/divmora/code-review-bot/blob/main/README.md)
- [nhatvu148/pr-review-core](https://github.com/nhatvu148/pr-review-core/blob/main/README.md)

### Secondary sources

- [RankAgents](https://rankagents.app/blog/orca-bots-review)
- [AI Heartland](https://ai-heartland.com/agent/orca-bots/)
- [Zenn](https://zenn.dev/nazo/articles/761a850bab4261)
- [YouTube](https://www.youtube.com/watch?v=-GUrusX0tNM)
