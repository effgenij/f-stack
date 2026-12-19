# Design

## Context

f-stack 0.6.0 содержит 21 скилл `f-*`, шесть ролей Pi, расширение Pi и пять
схем OpenSpec (`task`, `lite`, `full`, `deep`, `bugfix`). Для Apply уже
принят опциональный Orca Ensemble backend (ADR-0002): team-файл
`f-stack-apply`, детерминированный мост
`skills/f-apply/scripts/ensemble.py` и позадачные доказательства в расширении.

Планирование пока идёт в одной сессии по `docs/workflows.md`: `f-stack`
предлагает схему и создаёт change; для `lite`/`full` — `f-proposal` →
`f-spec` → `f-design` → `f-tasks`; `f-proposal` предлагает нумерованные
варианты (lplan), grilling только в спорной ветке; `f-doubt` при
необходимости привлекает свежего адверсариального ревьюера (≤3 раунда).
Схема `deep` добавляет `plan.md` и `plan-review.md` поверх `full`.

Установленный Orca Ensemble 0.5.27 даёт team-режим: лид общается с
пользователем, члены стартуют в checkout лида со своим `agent`/`model`/
`effort`, роли и `candidates` задаются в `.agents/teams/*.team.json`, есть
общая доска с зависимостями, brief и подтверждение пользователя, review
round; `autoApprove` по умолчанию выключен. `orca-ensemble start` запускает
сессию (в том числе с `--worktree <name>`), `orca worktree create` создаёт
Orca-managed worktree; скилл `orca-cli` даёт version-matched команды.

## Goals / Non-Goals

**Goals:**

- Опциональное планирование change через Orca Ensemble по явному запросу,
  отдельно от Apply и без второго источника состояния.
- Team-файл `f-stack-plan` (lead Pi + `explorer` + `writer` + `doubt`) и
  скилл `f-stack-plan`, который создаёт отдельный worktree метарепозитория
  через `orca-cli` и стартует команду в нём.
- Удалить схему `deep` из поставки, роутинга, установки, тестов и активных
  доков, сохранив её краткое описание в документации.
- Проверяемость без живого Orca (структура шаблона, установка, списки скиллов
  и схем, тесты) и документация/ADR-0004.

**Non-Goals:**

- QA-команда, security/perf роли и скиллы, окружение dev server — следующие
  change'и.
- Изменения Apply-команды, `ensemble.py`, `f-stack.ts`, `changeRoot` между
  meta- и product-worktree.
- Плагин Orca, форк `orca-ensemble`, `swarm`, Bots, автопубликация.

## Decisions

### D1. План и Apply — разные стадии и разные команды

Plan-команда `f-stack-plan` существует только до Apply: она доводит change
до согласованных `proposal`/`specs`/`design`/`tasks` и останавливается.
Apply остаётся отдельной стадией с текущим поведением (субагенты Pi по
умолчанию или опциональный Ensemble-backend Apply по ADR-0002). Одна
команда на план и Apply отвергнута: члены живут в checkout лида, а план и
Apply требуют разных worktree (метарепозиторий и продукт), разных ролей,
моделей и человеческих гейтов.

### D2. Team-файл `f-stack-plan`

`templates/teams/f-stack-plan.team.json` — валидный по TeamSchema JSON:
`version: 1`, `name: "f-stack-plan"`, `goal` про планирование до Apply,
`mode: "team"`, `autoApprove: false`, `language: "en"`,
`lead: { "agent": "pi" }`, `roles`:

- `explorer` — `f-explore`, `f-search`; read-only факты, ссылки, пробелы;
- `writer` — `f-proposal`, `f-spec`, `f-design`, `f-tasks`; пишет только
  артефакты change по согласованным решениям;
- `doubt` — `f-doubt`, `f-review`; другая модель в проектном team-файле,
  read-only, не одобряет свою работу.

`folders: []`, `candidates: []`, `model`/`effort` не заданы — действуют
настройки CLI; проектный team-файл MAY задать `doubt` сильную модель другого
провайдера. В `instructions` каждой роли — ссылка на скилл, формат ответа
`PASS / ISSUES / BLOCKED` и явный запрет правок кода, commit, push, MR,
merge, архива и трекера; у `doubt` — «не одобрять собственную работу».
Лид остаётся `pi`, потому что расширение Pi даёт ему инструменты
`f_route`/`f_status`/`f_done` и гейты `/f-stack`. `install-skills.sh
--with-ensemble` копирует оба шаблона в `.agents/teams/`.

### D3. Скилл `f-stack-plan` и meta-worktree

`skills/f-stack-plan/SKILL.md` (английский) имеет два раздела:

- **Start** (в сессии-инициаторе): только по явному запросу и только для
  `lite`/`full`; `task`/`bugfix` остаются в обычной сессии. Проверить
  доступность Orca, Ensemble, `agent-team` и team-файла (можно использовать
  `detect` из `skills/f-apply/scripts/ensemble.py`); при недоступности
  назвать причину и остаться на обычной сессии или остановиться, если
  пользователь требует Ensemble. Согласовать `id` change и схему. Через скилл
  `orca-cli` создать отдельный worktree метарепозитория
  (`orca worktree create --name <slug> ... --json`) и получить его путь;
  затем стартовать команду в нём:
  `orca-ensemble start <worktree-path> --team f-stack-plan --mode team
  "<запрос, id change, схема; следовать разделу Lead скилла f-stack-plan>"
  --json`. Эквивалент для версий Orca, где старт по пути worktree не
  проходит: `orca-ensemble start <meta-repo> --team f-stack-plan --mode team
  --worktree <slug> --json`.
- **Lead** (внутри worktree): координация планирования через `f-proposal`,
  `f-spec`, `f-design`, `f-tasks`; лид — единственный, кто говорит с
  пользователем; intake и brief фиксируют change, схему, роли и границы;
  подтверждение брифа пользователем в team-режиме считается разрешением на
  планирование (не Apply), `autoApprove` не включается. После подтверждения
  лид создаёт change (`openspec new change <id> --schema <schema>`) и ведёт
  стадии: `explorer` собирает факты, лид задаёт решения нумерованными
  вариантами по влиянию (lplan) и grilling только в спорной ветке, `writer`
  пишет артефакты, `doubt` проверяет артефакты и рискованные решения, лид
  классифицирует находки и возвращает реальные `writer` (контекст
  сохраняется, ≤3 раунда; смена контракта — пользователю в `f-proposal`).
  Перед показом плана артефакты проверяются `openspec status`/`validate`.
  Финальный план показывается пользователю, затем лид останавливается до
  явного «реализуй»; Apply и публикации в plan-команде не выполняются.

Worktree на change изолирует одновременные планирования: артефакты лежат в
`openspec/changes/<id>/` ветки этого worktree, продуктовые репозитории не
затрагиваются. Так как cwd лида фиксируется при старте, worktree создаётся до
запуска `f-stack-plan`. Отдельный детерминированный helper в этом change не
добавляется: планирование интерактивно, а существующие `orca-cli` и
`orca-ensemble` закрывают механическую часть; helper появится только по
фактическому трению пилота.

### D4. Человеческие гейты

Подтверждение брифа plan-команды в team-режиме — это разрешение на
планирование и запись артефактов change, а не на Apply. Apply остаётся
отдельным явным «реализуй» после показа финального плана; plan-команда
никогда не переходит к реализации. В обычной сессии гейты прежние:
«оформи change» разрешает артефакты, «реализуй» — Apply.

### D5. Удаление схемы `deep`

`deep` дублирует `full` + независимое ревью плана; в plan-команде эту роль
выполняет `doubt`, а в обычной сессии — `f-doubt`/`f-review`. Удаляются:
`schemas/deep/` и `openspec/schemas/deep/`, ключ `deep` в
`contract/route.json`, упоминания в `skills/f-stack` (таблица маршрутов),
`skills/f-proposal`/`f-spec`/`f-design`, `SCHEMAS` в
`skills/f-doctor/scripts/doctor.py`, список схем в `install-skills.sh`,
deep-проверки в `test/feature.test.sh`, `test/extension.test.sh`,
`test/skills.test.sh`, `test/contract.test.sh`, активные таблицы и счётчики
в `README.md`, `docs/guide.md`, `docs/workflows.md`, `docs/installation.md`.
В `docs/guide.md` остаётся короткая историческая заметка: `deep` — это был
`full` + `plan` + `plan-review`, схема удалена и при необходимости
восстанавливается из истории git. `CHANGELOG.md` фиксирует удаление.
Исторические `docs/redesign-decisions.md` и research-доки не переписываются.

### D6. Существующий Apply-backend не меняется

`templates/teams/f-stack-apply.team.json`, `ensemble.py` и гейты расширения
остаются как есть; `--with-ensemble` лишь дополнительно копирует plan-шаблон.
Связывание meta-worktree change'а с продуктом для Apply (`--change-root`)
вынесено в следующий change.

### D7. Проверки без живого Orca

Живой Orca нужен только для пилота. Детерминированно проверяются:
`test/ensemble.test.sh` — JSON-структура plan-шаблона, роли, запреты,
`autoApprove: false`, отсутствие обязательных `model`, установка обоих
шаблонов `--with-ensemble`; `test/contract.test.sh` — соответствие
`contract/route.json` и `schemas/` (четыре схемы); `test/feature.test.sh` —
валидность и создание change только для `task`/`lite`/`full`/`bugfix`;
`test/extension.test.sh` — сценарии без deep-фикстуры; `test/skills.test.sh`
— установка `f-stack-plan`, отсутствие deep и наличие обоих team-файлов;
`test/tools.test.sh` — `f-doctor` перечисляет 22 скилла и четыре схемы.
Статические grep-проверки в тестах или ревью убеждаются, что активные файлы
не ссылаются на `deep`, а `docs/guide.md` содержит только историческую
заметку.

## Risks / Trade-offs

- **Накладные расходы plan-команды.** Для небольшого change команда дороже
  одной сессии. Митигация: только по явному запросу пользователя;
  `task`/`bugfix` — обычная сессия.
- **Общий checkout у членов.** Все члены работают в worktree лида; `claim`
  не изоляция. Митигация: один `writer` пишет артефакты, `explorer` и `doubt`
  read-only, шаблон запрещает правки кода и публикацию, лид проверяет
  артефакты и `git status`.
- **Полный доступ терминальных членов.** Ограничения держатся на инструкциях
  ролей и проверке лидом; расширение Pi гейтит только лида. Митигация:
  короткие инструкции ролей, отдельные зоны ответственности, проверка
  `openspec validate` и diff перед показом плана.
- **Team-файл и скиллы в новом worktree.** Если `.agents/teams` не в git
  или скиллы не установлены глобально, новый worktree их не увидит.
  Митигация: шаблон ставится в проект и живёт в git (ADR-0002); при
  недоступности `detect`/команды скилл называет причину и остаётся на
  обычной сессии.
- **Модель `doubt` зависит от машины.** Шаблон без `model` валиден, но
  другая модель задаётся в проектном team-файле; если модель недоступна,
  лид использует доступную или спрашивает владельца.
- **Удаление `deep` ломает её пользователей.** Намеренное изменение:
  описано в `CHANGELOG.md` и исторической заметке; восстановление возможно из
  истории git.
- **Orca CLI/плагин меняются.** Скилл `orca-cli` version-matched; при
  недоступности или отличии команды скилл фиксирует `BLOCKED` и не угадывает
  флаги.

## Verification

Сценарии привязаны к требованиям спецификаций и существующим швам
`test/*.sh`.

### Scenario: Plan team file is valid and installed

- **Given** шаблон `templates/teams/f-stack-plan.team.json`
- **When** `test/ensemble.test.sh` разбирает JSON и запускает установку
  `--with-ensemble`
- **Then** `mode` — `team`, `autoApprove` — false, `lead.agent` — `pi`, есть
  роли `explorer`, `writer`, `doubt` с инструкциями `f-*` и запретом
  публикации, а установка создаёт оба team-файла

### Scenario: Deep schema is removed from delivery

- **Given** удалённый каталог `schemas/deep/` и обновлённые списки
- **When** запускаются `test/contract.test.sh`, `test/feature.test.sh`,
  `test/extension.test.sh`, `test/skills.test.sh`, `test/tools.test.sh` и
  `openspec schema validate` для оставшихся схем
- **Then** все проверки проходят, `deep` нигде не требуется, а
  `contract/route.json` совпадает с `schemas/` (`task`, `lite`, `full`,
  `bugfix`)

### Scenario: Skill and lists reference plan team

- **Given** новый `skills/f-stack-plan/SKILL.md`
- **When** запускаются `test/skills.test.sh` и `test/tools.test.sh`, а также
  проверка содержимого скилла
- **Then** скилл установлен, `f-doctor` и документация перечисляют 22 скилла
  и четыре схемы, а скилл содержит команды `orca worktree create` и
  `orca-ensemble start --team f-stack-plan`

### Scenario: Docs keep deep history only

- **Given** обновлённые `README.md`, `docs/guide.md`, `docs/workflows.md`,
  `docs/installation.md`, `CHANGELOG.md`
- **When** проверяются grep-совпадения и ссылки на файлы/ADR вручную
- **Then** активные таблицы предлагают четыре схемы, `deep` упоминается
  только в исторической заметке и записи changelog, а ссылки валидны

### Scenario: Plan team pilot

- **Given** небольшой `lite`/`full` change и явный запрос пользователя на
  Ensemble-планирование
- **When** скилл создаёт meta-worktree через `orca-cli` и стартует в нём
  `f-stack-plan`, лид ведёт диалог, `explorer`/`writer`/`doubt` работают,
  находки `doubt` возвращаются `writer` (≤3 раунда), а финальный план показан
- **Then** Apply не запускается, в продуктовых репозиториях нет правок и
  публикаций, а отчёт пилота содержит ссылку на run report и worktree change;
  при недоступности Orca/Ensemble фиксируется `BLOCKED` с причиной

## Migration Plan

Порядок реализации:

1. Удалить `deep` из схем, роутинга, скиллов, установщика, `f-doctor`, тестов
   и активных доков; оставить историческую заметку и запись в `CHANGELOG.md`.
2. Добавить `templates/teams/f-stack-plan.team.json` и расширить установку
   `--with-ensemble` на оба шаблона, дополнить `test/ensemble.test.sh`.
3. Добавить `skills/f-stack-plan/SKILL.md`, список скилла в установщике,
   `f-doctor` и тестах, обновить счётчики в документации.
4. Записать ADR-0004 и обновить `docs/workflows.md`, `docs/guide.md`,
   `docs/installation.md`, `README.md`.
5. Прогнать все `bash test/*.sh` и проверки OpenSpec; провести живой пилот
   по отдельному разрешению пользователя.

Совместимость: без явного запроса и без Orca процесс не меняется; установка
`--with-ensemble` расширяется с одного шаблона до двух; удаление `deep` —
намеренное изменение, описанное в `CHANGELOG.md`. Откат — обратить файлы
change'а; существующий `orca-ensemble-apply` и его гейты остаются
нетронутыми.
