# Tasks

## 1. Удаление схемы deep из поставки и роутинга

- [x] 1.1 Удалить `schemas/deep/` и `openspec/schemas/deep/`; убрать `deep`
  из `contract/route.json`, `skills/f-stack/SKILL.md` (таблица маршрутов),
  `skills/f-proposal/SKILL.md`, `skills/f-spec/SKILL.md`,
  `skills/f-design/SKILL.md`, `skills/f-doctor/scripts/doctor.py` (`SCHEMAS`),
  `install-skills.sh` (список схем) и тестов `test/feature.test.sh`,
  `test/extension.test.sh`, `test/skills.test.sh`, `test/contract.test.sh`,
  заменив deep-сценарии проверками оставшихся маршрутов. Требование:
  `schema-catalog` — Four Schemas Are Delivered. Зависимости: нет.
  Проверка: `test ! -d schemas/deep && test ! -d openspec/schemas/deep`;
  `grep -R "schemas/deep\|schema deep\|demo-deep" contract skills
  install-skills.sh test` пусто; `bash test/contract.test.sh`,
  `bash test/feature.test.sh`, `bash test/extension.test.sh`,
  `bash test/skills.test.sh`, `bash test/tools.test.sh`;
  `openspec schema validate task && openspec schema validate lite &&
  openspec schema validate full && openspec schema validate bugfix`.
- [x] 1.2 Обновить активные доки и счётчики (`README.md`, `docs/guide.md`,
  `docs/workflows.md`, `docs/installation.md`, `CHANGELOG.md`): четыре схемы
  и `task`/`lite`/`full`/`bugfix`; в `docs/guide.md` оставить историческую
  заметку, что `deep` — это был `full` + `plan` + `plan-review`, схема
  удалена и при необходимости берётся из истории git. Требование:
  `schema-catalog` — Deep Description Is Kept in Docs Only; Four Schemas Are
  Delivered. Зависимости: 1.1. Проверка:
  `grep -R "deep" README.md docs/guide.md docs/workflows.md
  docs/installation.md CHANGELOG.md` находит только историческую заметку,
  changelog и исторические research-документы; `bash test/skills.test.sh`.

## 2. Team-файл f-stack-plan и установка

- [x] 2.1 Создать `templates/teams/f-stack-plan.team.json` (version 1,
  name `f-stack-plan`, goal про планирование до Apply, mode `team`,
  `autoApprove: false`, language `en`, `lead: { "agent": "pi" }`, роли
  `explorer`, `writer`, `doubt`, `folders: []`, без `model`; инструкции
  ссылаются на `f-explore`/`f-search`, `f-proposal`/`f-spec`/`f-design`/
  `f-tasks`, `f-doubt`/`f-review`, формат `PASS / ISSUES / BLOCKED` и
  запрещают правки кода, commit, push, MR, merge, архив и трекер; у `doubt`
  — «не одобрять собственную работу»). Расширить
  `install-skills.sh --with-ensemble` на копирование обоих шаблонов (apply и
  plan) и обновить `test/ensemble.test.sh` проверкой структуры и установки.
  Требование: `plan-ensemble` — Plan Team Profile File. Зависимости: нет.
  Проверка: `bash test/ensemble.test.sh`; установка
  `sh install-skills.sh <tmp> --with-ensemble` создаёт оба файла.

## 3. Скилл f-stack-plan и запуск в meta-worktree

- [x] 3.1 Добавить `skills/f-stack-plan/SKILL.md` на английском. Раздел Start:
  только по явному запросу; `lite`/`full`; `task`/`bugfix` — обычная сессия;
  проверить Orca/Ensemble/`agent-team`/team-файл (`detect` из
  `skills/f-apply/scripts/ensemble.py`), иначе назвать причину и остаться на
  обычной сессии или остановиться, если пользователь требует Ensemble;
  согласовать схему и id change; через `orca-cli` создать отдельный worktree
  метарепозитория (`orca worktree create --name <slug> ... --json`) и
  стартовать в нём `orca-ensemble start <worktree-path> --team f-stack-plan
  --mode team ... --json` (эквивалент `--worktree <slug>`). Раздел Lead:
  intake/brief, единственный диалог с пользователем, нумерованные варианты
  по влиянию и grilling только в спорной ветке, подтверждение брифа как
  разрешение планирования (не Apply), запись `proposal` → `specs` →
  `design` → `tasks` через `writer` только после согласия, `doubt` с другой
  моделью и возврат находок `writer` (≤3 раунда, смена контракта — в
  `f-proposal`), проверка артефактов `openspec status`/`validate`, показ
  финального плана и остановка до явного Apply; запрет правок кода и
  публикаций. Зарегистрировать скилл в `install-skills.sh`,
  `skills/f-doctor/scripts/doctor.py`, `test/skills.test.sh`, обновить
  счётчики скиллов (22) в README и доках. Требование: `plan-ensemble` — Meta
  Worktree Per Change, Ensemble Plan Falls Back When Unavailable, Plan Lead
  Owns User Dialogue, Plan Lead Gates Artifacts and Apply, Plan Member Roles,
  Doubt Loop and OpenSpec Checks, Plan Team Does Not Implement or Publish.
  Зависимости: 2.1. Проверка: `bash test/skills.test.sh`,
  `bash test/tools.test.sh`; статическая проверка, что скилл содержит
  `orca worktree create` и `orca-ensemble start --team f-stack-plan`;
  `grep` отсутствия `deep`.

## 4. Документация и ADR-0004

- [x] 4.1 Записать `docs/adr/0004-orca-ensemble-plan.md` (plan-команда —
  отдельная опциональная стадия, состав ролей и модель `doubt`, meta-worktree
  через `orca-cli`, гейт планирования, отсутствие Apply, удаление `deep` с
  историческим описанием). Обновить `docs/workflows.md` (раздел «Orca
  Ensemble как backend Plan» рядом с Apply), `docs/guide.md` (как запустить
  `f-stack-plan`, worktree, роли, остановка до Apply, историческая заметка о
  `deep`), `docs/installation.md` (`--with-ensemble` копирует оба шаблона),
  `README.md` (22 скилла, четыре схемы, описание). Требование:
  `plan-ensemble` — Plan Team Profile File, Meta Worktree Per Change, Plan
  Lead Owns User Dialogue, Plan Lead Gates Artifacts and Apply;
  `schema-catalog` — Deep Description Is Kept in Docs Only. Зависимости:
  1.2, 2.1, 3.1. Проверка:
  `bash test/skills.test.sh`; проверить ссылки на файлы/ADR вручную;
  `grep` не находит `deep` в активных таблицах.

## 5. Общая проверка и пилот

- [x] 5.1 Прогнать все штатные проверки проекта: `bash test/*.sh`,
  `openspec schema validate` для `task`, `lite`, `full`, `bugfix`,
  `openspec validate orca-ensemble-plan --strict` (если команда доступна);
  убедиться, что `git status` не содержит временных файлов. Требование:
  `plan-ensemble` — Plan Team Profile File; `schema-catalog` — Four Schemas
  Are Delivered. Зависимости: 1.1, 2.1, 3.1, 4.1. Проверка: все команды
  завершились с кодом 0.
- [ ] 5.2 После отдельного разрешения пользователя провести пилот по явному
  запросу для небольшого `lite`/`full` change: скилл создаёт meta-worktree
  через `orca-cli` и стартует `f-stack-plan`; лид ведёт диалог, `explorer`,
  `writer` и `doubt` работают, находки `doubt` возвращаются `writer`
  (≤3 раунда), финальный план показан, Apply не запускается, в продуктовых
  репозиториях нет правок и публикаций. Если Orca, Ensemble или `agent-team`
  недоступны — зафиксировать `BLOCKED` с причиной и оставить задачу открытой.
  Требование: `plan-ensemble` — Meta Worktree Per Change, Plan Lead Owns
  User Dialogue, Plan Lead Gates Artifacts and Apply, Plan Member Roles,
  Doubt Loop and OpenSpec Checks, Plan Team Does Not Implement or Publish.
  Зависимости: 5.1. Проверка: отчёт пилота со ссылкой на run report,
  worktree change и отсутствием изменений кода.
