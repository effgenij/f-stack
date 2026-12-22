# Proposal

## Goal

Сделать планирование change через Orca Ensemble опциональным backend'ом
(`f-stack-plan`, только по явному запросу) и убрать схему `deep` из поставки
и маршрутов. Критерий готовности: на `lite`/`full` change по явному запросу
скилл создаёт отдельный worktree метарепозитория и стартует в нём команду
`f-stack-plan`, которая доводит артефакты change до согласованного плана без
ролей Apply; `deep` отсутствует в коде, установке, тестах и активных доках,
а её краткое описание сохранено как историческое.

## Scope

### In scope

- Шаблон `templates/teams/f-stack-plan.team.json`: `version: 1`,
  `name: "f-stack-plan"`, `mode: "team"`, `autoApprove: false`,
  `language: "en"`, `lead: { "agent": "pi" }`, роли `explorer`, `writer`,
  `doubt`, `folders: []`, без обязательных `model`. Инструкции ролей
  ссылаются на `f-*` и запрещают правки кода, commit, push, MR, merge,
  архив change и запись в трекер. Установка `--with-ensemble` копирует оба
  шаблона — apply и plan.
- Скилл `skills/f-stack-plan/SKILL.md` на английском:
  - Start: только по явному запросу; поддерживаются `lite` и `full`;
    проверка доступности Orca, Ensemble, `agent-team` и team-файла, иначе
    назвать причину и остаться на обычной сессии планирования (или
    остановиться, если пользователь требует Ensemble); выбор/подтверждение
    схемы и id change; создание отдельного worktree метарепозитория через
    `orca-cli` (`orca worktree create`) и запуск в нём `f-stack-plan`
    (`orca-ensemble start <worktree-path> --team f-stack-plan --mode team`).
  - Lead: координация планирования в team-режиме — единственный диалог с
    пользователем, факты через `explorer`, нумерованные варианты по влиянию
    (lplan), grilling только в спорной ветке, запись `proposal` → `specs` →
    `design` → `tasks` через `writer` после явного согласия, adversarial
    проверка `doubt` с другой моделью и возврат находок `writer` (≤3 раунда),
    проверка артефактов командами OpenSpec, показ финального плана и
    остановка до явного Apply.
- Ограничения plan-команды: никаких Apply-ролей, правок кода продукта и
  публикации; Apply остаётся отдельной стадией. Существующий
  Ensemble-backend Apply (ADR-0002) и его team-файл не меняются.
- Удаление `deep`: `schemas/deep/` и `openspec/schemas/deep/`, запись в
  `contract/route.json`, упоминания в `f-stack`, `f-proposal`, `f-spec`,
  `f-design`, `f-doctor`, `install-skills.sh`, тестах и активных таблицах
  документации; в поставке остаются `task`, `lite`, `full`, `bugfix`.
  В документации остаётся короткое историческое описание `deep` с пометкой,
  что схема удалена и при необходимости восстанавливается из истории git.
- Документация (`docs/workflows.md`, `docs/guide.md`, `docs/installation.md`,
  `README.md`, `CHANGELOG.md`), ADR-0004 и тесты шаблона, установки, скиллов,
  схем и роутинга.

### Out of scope

- QA-команда `f-stack-qa`, роли security/perf, скиллы `f-security`/`f-perf`
  и окружение dev server (OrbStack/WSL/Docker) — отдельные следующие change'и.
- Стык `changeRoot`/`--change-root` между meta-worktree и product-worktree для
  Apply, изменения `skills/f-apply/scripts/ensemble.py` и
  `extensions/f-stack.ts`.
- Изменения существующего apply team-файла и поведения Ensemble-backend Apply
  кроме копирования plan-шаблона в установке `--with-ensemble`.
- Собственный плагин Orca, форк `orca-ensemble`, режим `swarm`, Orca Bots,
  автоматическая публикация и архив.

## Facts

- `verified`: в f-stack 0.6.0 — 21 скилл `f-*`, пять схем OpenSpec
  (`task`/`lite`/`full`/`deep`/`bugfix`), расширение Pi и Ensemble-backend
  Apply (ADR-0002). `skills/f-apply/scripts/ensemble.py` содержит `detect`,
  а `templates/teams/f-stack-apply.team.json` ставится
  `install-skills.sh --with-ensemble`.
- `verified`: установленный Orca Ensemble 0.5.27; CLI `orca-ensemble start
  <path> --team <name|file> --mode team --worktree <name> --json`, `wait`,
  `report`, `say`, `confirm`; team-режим делает intake, brief, kickoff с
  подтверждением пользователя, общую доску с зависимостями и review round.
  `autoApprove: false` по умолчанию; роли имеют `agent`, `model?`, `effort?`,
  `folders[]`, `instructions`; члены стартуют в checkout лида.
- `verified`: `orca worktree create --name <name> [--repo ...] --json` создаёт
  Orca-managed worktree; `orca worktree list/show/current --json` дают путь и
  селектор. Скилл `orca-cli` загружает version-matched гид и предпочитается
  прямому `git worktree`.
- `verified`: в `docs/workflows.md`, методологии и `schemas/full` планирование
  идёт `f-proposal` → `f-spec` → `f-design` → `f-tasks`; `f-proposal`
  предлагает нумерованные варианты и grilling только в спорной ветке;
  `f-doubt` — fresh adversarial reviewer, не более трёх раундов.
- `verified`: схема `deep` добавляет `plan.md` и `plan-review.md` поверх
  `full`; `deep` упоминается в `contract/route.json`, скиллах, `doctor.py`,
  `install-skills.sh`, тестах и активных доках (найдено grep).
- `verified`: на этой машине в `orca agent installed` входят `pi`, `codex`,
  `omp`, `gemini`, `hermes`, `opencode2`; модель `pi` задаётся как
  `provider/id`. `claude` есть в PATH, но не в списке агентов Orca.
- `open`: живой прогон plan-команды не выполнялся; модели `doubt` в
  проектном team-файле зависят от установленных CLI и аккаунтов Orca.

## Options Considered

1. **Отдельная plan-команда и отдельный Apply (выбрано).** Лид ведёт диалог
   и план в meta-worktree; Apply остаётся отдельной стадией/сессией, роли,
   модели и checkout не смешиваются, существующий Ensemble Apply не ломается.
2. **Одна команда `f-stack-change` на план и Apply.** Один контекст и доска,
   но члены стартуют в checkout лида, а план и Apply требуют разных worktree
   (метарепозиторий и продукт), разных ролей/моделей и разных человеческих
   гейтов; инструкции ролей и контекст лида смешиваются.
3. **Оставить `deep` и сделать plan-команду частью него.** Дублирует
   `plan`/`plan-review` артефакты, уже покрываемые ролью `doubt`, и
   усложняет маршрутизацию; владелец решил удалить `deep`.

## Decisions

- Планирование через Ensemble — опциональный backend и только по явному
  запросу пользователя: `lite`/`full` могут стартовать через `f-stack-plan`,
  `task`/`bugfix` планируются обычной сессией. Apply — отдельная стадия;
  существующий Ensemble-backend Apply остаётся опциональным (ADR-0002).
- Состав plan-команды: `lead` (Pi) + `explorer` + `writer` + `doubt`,
  `mode: team`, `autoApprove: false`. `doubt` в проектном team-файле получает
  сильную модель другого провайдера; шаблон в git остаётся без `model`.
- Worktree: сначала скилл через `orca-cli` создаёт отдельный worktree
  метарепозитория, затем в нём стартует `f-stack-plan`. Все артефакты change
  лежат в `openspec/changes/<id>/` этого worktree; соседние change'и
  используют разные worktree; продуктовые репозитории не трогаются.
- `deep` удаляется из поставки, кода, тестов и активных доков; краткое
  описание остаётся в документации как историческое. Записи в
  `docs/redesign-decisions.md`, `docs/skills-*` и другие исторические
  документы не переписываются.

## Assumptions

- В метарепозитории проекта `.agents/teams/f-stack-plan.team.json` и нужные
  `f-*`-скиллы доступны в новом worktree (team-файл живёт в git по ADR-0002;
  скиллы установлены глобально или в проект).
- Созданный через `orca worktree create` worktree виден Orca как проект или
  workspace folder, поэтому `orca-ensemble start <worktree-path>` находит
  team-файл. Если конкретная версия Orca так не умеет, используется
  эквивалентный запуск `orca-ensemble start <meta-repo> --worktree <slug>`.
- Владелец может поправить модель `doubt` в проектном team-файле, если
  дефолтная модель недоступна или не подходит.

## Open Questions

- Нужен ли отдельный детерминированный helper для создания worktree/id после
  пилота — решается по фактическому трению; сначала достаточно скилла и
  `orca-cli`.
- Нужна ли отдельная панель Orca или плагин — вне этого change.

## Capabilities

### New Capabilities

- `plan-ensemble` — запуск и ведение планирования change через Orca Ensemble:
  явный запрос, team-файл, worktree метарепозитория, роли, doubt-цикл и
  границы разрешений.
- `schema-catalog` — состав поставляемых схем OpenSpec и его отражение в
  роутинге, установке, диагностике, тестах и документации; удаление `deep`
  с историческим описанием.

### Modified Capabilities

Нет: действующих спецификаций в `openspec/specs/` пока нет.

## Impact

- Новые файлы: `templates/teams/f-stack-plan.team.json`,
  `skills/f-stack-plan/SKILL.md`, `docs/adr/0004-orca-ensemble-plan.md`;
  удаляется `schemas/deep/` и установленная копия `openspec/schemas/deep/`.
- Меняются: `install-skills.sh`, `contract/route.json`,
  `skills/f-stack/SKILL.md`, `skills/f-proposal/SKILL.md`,
  `skills/f-spec/SKILL.md`, `skills/f-design/SKILL.md`,
  `skills/f-doctor/scripts/doctor.py`, `docs/workflows.md`,
  `docs/guide.md`, `docs/installation.md`, `README.md`, `CHANGELOG.md`,
  `test/ensemble.test.sh`, `test/skills.test.sh`, `test/tools.test.sh`,
  `test/contract.test.sh`, `test/feature.test.sh`,
  `test/extension.test.sh`.
- Совместимость: без явного запроса и без Orca процесс не меняется;
  `--with-ensemble` теперь ставит два team-файла; удаление `deep` —
  намеренное изменение для её пользователей (описание в доках, восстановление
  из истории git).
- `orca-ensemble-apply` и его гейты не затрагиваются, кроме общих списков
  скиллов, схем и доков.
