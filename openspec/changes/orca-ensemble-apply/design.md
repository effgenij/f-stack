# Design

## Context

f-stack 0.6.0 — это набор скиллов `f-*` (`skills/`), схем OpenSpec (`schemas/`), профилей ролей Pi (`agents/`), расширения Pi (`extensions/f-stack.ts`, `extensions/f-stack-core.ts`) и установщика (`install-skills.sh`). В этом репозитории уже установлены OpenSpec 2.3.0, схемы `task`/`lite`/`full`/`deep`/`bugfix` и скиллы `f-*`.

Сейчас Apply ведёт `f-apply`: одна worktree на change, последовательно по умолчанию, каждая задача — в своём субагенте Pi со свежим контекстом, после задачи `f-verify` и `f-review`, фикс-цикл не более трёх раундов, чекбокс в `tasks.md` — только после проверок. Расширение Pi хранит в ветке сессии `FStackState` (`changeId`, `schema`, `approved`, `verified`, `reviewed`, `reviewRounds`) и перехватывает `tool_call`: до Apply блокирует правки и изменяющие команды, чекбоксы — без verify и одобренного ревью, архив — по `archiveBlocker`. Тесты — shell-скрипты `test/*.sh`, часть логики проверяется ввозом `extensions/f-stack-core.ts` под Node.

Orca Ensemble — внешний плагин Orca (`github.com/duegin/orca-ensemble`). Подтверждённые факты из его исходников и README:

- Team-файл `.agents/teams/<name>.team.json` (zod-схема `TeamSchema`): `version: 1`, `name`, `goal`, `mode` (`auto|team|delegation|swarm|none`), `autoApprove?`, `lead { agent, model?, effort?, surface? }`, `roles [{ name, agent, model?, effort?, surface?, folders[], instructions }]`, `candidates [{ name, agent, model?, effort?, surface?, notes }]`, `language?` (`zh|en`), `maxMembers?` (1–16).
- Режимы: `team` (intake с пользователем, общая доска, подтверждение брифа обязательно, кроме `autoApprove: true`), `delegation` (intake нет, изолированные пакеты), `swarm` (intake, передачи между членами).
- Агентам, запущенным Orca, доступен `agent-team` (lead: `status`, `role`, `delegate`, `brief`, `kickoff`, `tasks`, `broadcast`, `send`, `wait`, `board`, `close`; member: `read`, `post`, `claim`, `task`, `handoff`, `report`). Внешний CLI `orca-ensemble` (`start`, `wait`, `say`, `confirm`, `report`, `sessions`, `status`, `mode`, `end`, с `--json`) ставится из Orca command palette. Состояние — в `~/.orca-ensemble`, отчёты открываются ссылками в `.agents/runs/`.
- Члены работают в checkout лида; `pi` всегда стартует в терминале; терминальные члены получают полный доступ (`--dangerously-skip-permissions` и аналоги); для `pi` модель задаётся как `provider/id`.
- На этой машине Orca 1.4.314, `agent-team` есть в `~/.local/bin`, есть сокет `~/.orca-ensemble`; бинарник `orca-ensemble` в `PATH` не найден.

## Goals / Non-Goals

**Goals:**

- Оркестрация Apply через Orca Ensemble без второго источника состояния: OpenSpec остаётся единственным местом плана и прогресса.
- Детерминированный мост `f-apply` для payload'ов задач, вызова CLI и разбора отчёта.
- Машинные гейты: позадачный чекбокс-гейт и запрет публикующих команд без записанного разрешения.
- Шаблон team-файла с ролями f-stack, единственный человеческий гейт Apply, `autoApprove: false`.
- Проверяемость без Orca (фейковый CLI) и диагностика доступности в `f-doctor`.
- ADR-0002, обновление скилла и документации.

**Non-Goals:**

- Плагин Orca, форк `orca-ensemble`, GUI-панель.
- Orca Bots, расписания, Redmine и трекер.
- Собственный сервис или файл состояния в репозитории.
- Автоматические commit, push, MR, merge, архив, запись в трекер.
- Изменение схем OpenSpec или выбор моделей сверх team-файла.

## Decisions

### D1. Backend и роли сессии

- Координатор f-stack в терминале Orca становится lead через `agent-team` (у него есть `ORCA_TERMINAL_HANDLE` и `agent-team` в `PATH`). Для координатора вне Orca — `orca-ensemble start <project> --team f-stack-apply --mode delegation --worktree <change> --json`, затем `wait` / `report --json`; лид получает готовый список задач из `tasks.md` и не перепланирует его.
- Выбор backend'а: по умолчанию Pi-субагенты; Ensemble — только по явному выбору пользователя или если координатор в Orca и пользователь выбрал Ensemble. Отсутствие `agent-team`, сокета плагина или CLI — причина остаться на Pi (или остановиться по требованию пользователя).
- Режим: `delegation` для независимых пакетов и внешнего запуска; `team` — когда нужна общая доска и зависимости. `swarm` не используется. Встроенный review round Ensemble — черновая самопроверка, не замена `f-review`.

### D2. Детерминированный мост `skills/f-apply/scripts/ensemble.py`

Python 3.9+ по образцу `skills/f-doctor/scripts/doctor.py` и `skills/f-verify/scripts/check.py`. Один скрипт, без записи файлов состояния; весь вывод в stdout. Разрешение бинарника: `ORCA_ENSEMBLE_BIN` или `orca-ensemble` в `PATH`; домашний каталог плагина — `ORCA_ENSEMBLE_HOME` или `~/.orca-ensemble`.

| Команда | Вход | Выход (JSON или Markdown) |
| --- | --- | --- |
| `detect` | `--project <path>` | `{ ok, orca, agent_team, orca_ensemble, socket, reason? }`; ничего не меняет |
| `plan` | `--change <id> [--project <path>]` | `{ change, schema, tasks: [{ key, number, title, line, checked, deps }] }` из `tasks.md`; `key` — `T<номер>` (например `T2` для `2.`, `T2.1` для `2.1`), привязка считается заново из `tasks.md`, без sidecar-файла |
| `brief` | `--change <id> [--task <key>]` | Markdown-бриф: цель, ссылки на `openspec/changes/<id>/{proposal,design}.md`, `specs/...`, `tasks.md`, список задач или одна задача (номер, название, зависимости, критерий проверки), границы и запреты (не пересказывает артефакты) |
| `delegate` | `--change <id> --task <key> [--session <lead>] [--dry-run]` | payload для `agent-team delegate` / `orca-ensemble start`; идемпотентность — перед выдачей читает отчёт сессии и пропускает уже выданную задачу с тем же `key` |
| `report` | `--session <lead>` | нормализованный `{ session, mode, pendingConfirm, tasks: [{ key, ensembleTaskId, state, member, report }], members }` из `orca-ensemble report <lead> --json`; только чтение |
| `sync` | `--change <id> --session <lead>` | `{ change, mapping: [{ key, ensembleTaskId, state, member }], mismatch: [], blocked? }`; соединяет `plan` и `report`, `tasks.md` не меняет |

Коды выхода: `0` — успех, `2` — ошибка аргументов, `3` — `BLOCKED` (Orca, сокет или CLI недоступны), `4` — mismatch привязки задач (например, задача есть в отчёте, но отсутствует в `tasks.md`). Все команды поддерживают `--json`; ошибки и `BLOCKED` содержат `reason`. Скрипт ничего не пишет в `tasks.md`, `openspec/` и дом Orca.

Привязка `key ↔ ensembleTaskId` консервативна: из отчёта берутся идентификаторы задач, из `tasks.md` — номера; если соответствие неоднозначно, `sync` возвращает `mismatch` и не угадывает.

### D3. Шаблон team-файла

`templates/teams/f-stack-apply.team.json` — валидный по `TeamSchema` файл; установщик с новым флагом `--with-ensemble` копирует его в `.agents/teams/f-stack-apply.team.json` проекта. Значения:

- `version: 1`, `name: "f-stack-apply"`, `goal`: оркестрация Apply f-stack, `mode: "delegation"`, `autoApprove: false`, `language: "en"`.
- `lead: { agent: "pi" }`; без `model`/`effort` — действуют настройки CLI (профили моделей из `docs/workflows.md` переносятся в поля `model`/`effort` при необходимости; для `pi` — `provider/id`, например `opencode-go/deepseek-v4.1-flash`).
- `roles`: `implementer` (`f-implement`), `verifier` (`f-verify`), `reviewer` (`f-review`), `debugger` (`f-diagnose`); `folders: []`; в `instructions` каждой роли — ссылка на скилл, формат ответа `PASS / ISSUES / BLOCKED` и явный запрет commit, push, MR, merge, архива и трекера (у `reviewer` — «не одобрять собственную работу»).
- `candidates`: пусто; `maxMembers` не задан (действует 8).
- Шаблон не обязан загружаться в Orca без установленной модели: `model` не заполнен, тест проверяет структуру по схеме полей.

### D4. Единственный человеческий гейт

- В сессии, где пользователь общается с координатором-лидом, подтверждение брифа `team`-режима и есть разрешение Apply по показанному плану. Координатор не вызывает `agent-team kickoff` с собственной формулировкой вместо пользователя и не включает `autoApprove`.
- В `delegation`-режиме intake нет: достаточно `/f-stack apply` в сессии координатора; внешний `orca-ensemble start --mode delegation` выполняется только после этого разрешения.
- `/f-stack apply` остаётся гейтом правок в сессии координатора; члены Ensemble — отдельные сессии, на которые расширение не действует, поэтому их ограничения задаются инструкциями team-файла, а фактические результаты проверяет координатор.

### D5. Позадачный чекбокс-гейт расширения

- `TaskItem` в `f-stack-core.ts` получает стабильный `key` из номера строки (`1.1` → `"1.1"`, `1.` → `"1"`), если номер есть; строки без номера получают порядковый `key` (`"#3"`).
- `FStackState` расширяется `taskEvidence?: Record<string, { verified?: { version?: string; summary: string }, review?: { verdict: "approved" | "changes_requested"; round: number; summary: string } }>` (в `pi.appendEntry`, как остальное состояние; новых файлов в репозитории нет).
- Инструмент `f_done` получает необязательный `task` (ключ задачи) и `version` (например, короткий SHA или `working-tree`): при `task` запись идёт в `taskEvidence[key]`, существующие общие `verified`/`reviewed` остаются для финального ревью change. Если задача в change одна, `task` можно не указывать — ключ выводится из единственной строки `tasks.md`.
- Гейт в `tool_call` при правке `tasks.md`: для каждого новоотмеченного чекбокса требуется `taskEvidence[key].verified` и `taskEvidence[key].review.verdict === "approved"` с раундом не больше `maxRounds`; новый `changes_requested` сбрасывает `verified` этой задачи. Глобальные `state.verified`/`state.reviewed` больше не открывают чекбоксы. Для change без `tasks.md`-ключей (старые сессии) поведение сохраняется по глобальным флагам, пока не появится первая запись `taskEvidence`. Это исключение фиксируется в тесте.
- Ограничение: расширение не может криптографически доказать, какая версия дерева проверялась; оно обеспечивает запись доказательств и порядок раундов. Версия в записи нужна для отчёта и сверки координатором.

### D6. Гейт публикующих команд

- В `contract/route.json` добавляется `gates.publish`: `["commit", "push", "mr", "merge", "archive", "tracker"]`; `f-stack-core.ts` получает `publishAction(command)` — распознаёт `git commit`, `git push`, `gh pr create`/`glab mr create`, `gh pr merge`/`glab mr merge`/`git merge`, `openspec archive`, вызовы трекера (`redmine`, `gh issue`, `glab issue`). Список шаблонов живёт в ядре, тестируется юнит-тестами.
- `FStackState` расширяется `permissions?: Partial<Record<PublishAction, true>>`. Новый обработчик `/f-stack permit <action>[,<action>...]` (пользовательская команда, как `/f-stack apply`) записывает разрешение; агент не может записать его сам через инструмент.
- В `tool_call` для `bash`: если `publishAction(command)` есть и соответствующий флаг не записан — команда блокируется с просьбой к пользователю выполнить `/f-stack permit <action>` (или дать разрешение словами, после чего пользователь вводит команду). Архив дополнительно проходит существующий `archiveBlocker`. Правило действует до и после Apply.
- Совместимость: это ужесточение для существующих пользователей; описано в `docs/workflows.md` и `docs/guide.md`, тесты расширены.

### D7. `f-doctor`

В `inspect()` добавляется поле `ensemble`:

```json
{ "orca": true, "agent_team": true, "orca_ensemble": false, "socket": true }
```

Проверки: `orca` (учитывая `ORCA_CLI_COMMAND`, как сейчас), `agent-team` и `orca-ensemble` через `shutil.which`, каталог сокета `ORCA_ENSEMBLE_HOME` или `~/.orca-ensemble`. Ничего не устанавливается и не запускается; отсутствие показывается как запасной путь Pi, а не ошибка (код выхода не меняется). `test/tools.test.sh` дополняется проверкой формы отчёта.

### D8. Скилл, документация, ADR

- `skills/f-apply/SKILL.md`: новый раздел «Ensemble backend» — условия выбора, команды скрипта, единственный гейт, соответствие задач, позадачные доказательства, запреты публикации, worktree, внешний запуск.
- `docs/workflows.md` (раздел «Оркестрация»): backend Ensemble, ограничения (общий checkout, полный доступ членов, один гейт), ссылка на ADR-0002. `docs/guide.md`: установка CLI `orca-ensemble` из Orca command palette, team-файл, `/f-stack permit`.
- `docs/adr/0002-orca-ensemble-backend.md`: решение «Ensemble — опциональный backend исполнения Apply; состояние в OpenSpec; автоматизация через скрипт-мост и гейты расширения; плагин Orca не входит».
- `docs/installation.md`: флаг `--with-ensemble` и что он копирует. `install-skills.sh`: новый флаг в usage и фазе копирования, без изменения схемы по умолчанию.
- `docs/redesign-decisions.md` не переписывается; при необходимости в ADR-0002 ссылка на решение 13.

## Risks / Trade-offs

- **Полный доступ членов Ensemble.** Терминальные члены Orca запускаются с `--dangerously-skip-permissions`; запрет публикации держится на инструкциях роли и проверке координатором, а не на ОС. Митигация: короткий бриф, `folders`, `autoApprove: false`, явный запрет в `instructions`, координатор проверяет `git status`/diff до `f-pr`; для chat-членов права задаются настройкой Orca.
- **Общий checkout.** Параллельные члены в одном репозитории пишут в одно дерево; `claim` — рекомендация. Митигация: последовательный режим по умолчанию, параллельно — только разные репозитории/области или отдельные worktree и сессии.
- **Двойное подтверждение.** В `team`-режиме бриф подтверждает пользователь; если координатор попытается обойти этот шаг (`kickoff` без слов пользователя, `autoApprove: true`), теряется гейт. Митигация: `autoApprove: false` в шаблоне, запрет в скилле, тест шаблона; в `delegation` подтверждения нет по устройству режима.
- **Позадачный гейт меняет привычный поток.** Старые сессии без `taskEvidence` сохраняют глобальное поведение; после первой записи по задаче глобальные флаги не открывают чекбоксы. Описано в документации и тестах.
- **`orca-ensemble` CLI может отсутствовать** (на этой машине его нет в `PATH`). `detect`/`report`/`start` вернут `BLOCKED` с причиной; основной путь «координатор в Orca как lead» использует `agent-team` и не требует внешнего CLI. Установка CLI — из Orca command palette, документируется.
- **Привязка задач по номерам.** Если `tasks.md` переименовали или перенумеровали посреди прогона, `sync` вернёт `mismatch`; координатор сверяет вручную, `tasks.md` не перезаписывается автоматически.
- **Team-файл и модели.** Список моделей зависит от установленных CLI и аккаунтов Orca; шаблон без `model` валиден, но на пилоте модели ролей могут потребовать ручной настройки.
- **Гейт публикации — эвристика по командной строке.** Обход возможен через скрипт или алиас; гейт защищает типичные команды (`git commit/push`, `gh`/`glab`, `openspec archive`), а не является песочницей.

## Verification

Сценарии привязаны к требованиям спецификаций и существующим швам `test/*.sh`; юнит-логика — в `f-stack-core.ts` под Node, CLI-мост — с фейковым `orca-ensemble` (shell-скрипт в `test/fixtures/`) через `ORCA_ENSEMBLE_BIN`.

### Scenario: Team file template is valid

- **Given** шаблон `templates/teams/f-stack-apply.team.json`
- **When** тест разбирает JSON и проверяет поля схемы
- **Then** `version` равен 1, `autoApprove` — false, есть роли `implementer`, `verifier`, `reviewer`, `debugger` с инструкциями `f-*` и запретом commit/push/MR/merge/архива/трекера

### Scenario: Bridge plans tasks deterministically

- **Given** change с `tasks.md`, содержащим задачи `1.` и `2.`
- **When** запускается `ensemble.py plan --change <id> --json` дважды
- **Then** оба запуска возвращают одинаковый список с ключами `T1`, `T2` и не создают файлов

### Scenario: Repeated delegate is idempotent

- **Given** фейковый `orca-ensemble`, отчёт которого уже содержит задачу `T2`
- **When** запускается `ensemble.py delegate --change <id> --task T2 --session <lead> --json`
- **Then** повторная выдача не происходит, возвращается тот же `ensembleTaskId`

### Scenario: Orca unavailable

- **Given** `orca-ensemble` отсутствует в `PATH` и `ORCA_ENSEMBLE_BIN`
- **When** запускается `ensemble.py report --session <lead> --json`
- **Then** код выхода 3, в JSON `blocked: true` и причина, `tasks.md` не изменён

### Scenario: Checkbox blocked without per-task evidence

- **Given** задача `T2` отмечена `done` в отчёте Ensemble, но в состоянии сессии нет `taskEvidence["2"]`
- **When** агент пытается изменить `tasks.md`, отмечая чекбокс задачи 2
- **Then** `tool_call`-гейт расширения блокирует правку и называет причину (проверяется в `test/extension.test.sh` через `checkTaskGate` из ядра)

### Scenario: Checkbox allowed after verify and review

- **Given** для задачи 2 записаны `f-verify` и одобренный `f-review` её версии
- **When** агент отмечает чекбокс задачи 2
- **Then** правка разрешена

### Scenario: Publish commands require permission

- **Given** сессия после Apply, разрешение на commit не записано
- **When** перехватывается команда `git commit -m x`
- **Then** расширение блокирует её; после `/f-stack permit commit` команда разрешена

### Scenario: Doctor reports Ensemble availability

- **Given** окружение без `orca-ensemble`
- **When** запускается `f-doctor --json`
- **Then** в отчёте `ensemble.orca_ensemble` — false, остальные проверки на месте, код выхода не изменился из-за Ensemble

### Scenario: Ensemble Apply pilot

- **Given** небольшой согласованный change и пользователь, подтвердивший Apply в сессии координатора-лида Orca
- **When** координатор запускает задачи через `agent-team` с брифом из скрипта
- **Then** после `done` в доске чекбокс в `tasks.md` остаётся закрытым до `f-verify` и `f-review`, замечания возвращаются тому же исполнителю, публикаций в истории нет

Проверка «красного» до реализации: тесты гейтов (сценарии чекбокса и публикации) должны падать до правки `f-stack-core.ts`/`f-stack.ts`, тесты моста — до появления скрипта и фикстуры.

## Migration Plan

Порядок rollout:

1. Скрипт-мост и фикстура фейкового CLI + тесты (`test/ensemble.test.sh`).
2. Гейты расширения: `taskEvidence`, позадачный чекбокс-гейт, `/f-stack permit` и гейт публикации; тесты в `test/extension.test.sh`.
3. Шаблон team-файла, флаг `--with-ensemble` в установщике, тест шаблона и установки.
4. `f-doctor`, скилл `f-apply`, `docs/workflows.md`, `docs/guide.md`, `docs/installation.md`, ADR-0002.
5. Ручной пилот Ensemble на одном небольшом change по отдельному разрешению; результаты — в `f-retro`.

Совместимость: без Orca и выбранного backend'а Apply идёт субагентами Pi; схемы OpenSpec, артефакты изменения и формат `tasks.md` не меняются. Откат — обратить файлы изменения; состояние сессии с новыми полями обратно совместимо (поля необязательные). Старые сессии без `taskEvidence` работают по прежним глобальным флагам до первой записи по задаче.
