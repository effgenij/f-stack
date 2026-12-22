# plan-ensemble Specification

## Purpose

Планирование OpenSpec change через Orca Ensemble: явный запрос, отдельный
worktree метарепозитория, команда `f-stack-plan` и остановка до Apply.

## Requirements

### Requirement: Explicit Ensemble Plan Request

Планирование change через Orca Ensemble SHALL запускаться только по явному
запросу пользователя; обычная сессия планирования остаётся поведением по
умолчанию. Через `f-stack-plan` SHALL поддерживаться схемы `lite` и `full`;
`task` и `bugfix` SHALL планироваться в обычной сессии. Apply MUST NOT быть
частью plan-команды; существующий Ensemble-backend Apply остаётся отдельной
опциональной стадией.

#### Scenario: Explicit request for lite or full

- **WHEN** пользователь явно просит планировать `lite` или `full` change
  через Orca Ensemble
- **THEN** загружается скилл `f-stack-plan` и запускается plan-команда

#### Scenario: No explicit request

- **WHEN** пользователь не просил Ensemble для планирования
- **THEN** планирование идёт обычной сессией и plan-команда не запускается

#### Scenario: Task or bugfix planning

- **WHEN** пользователь планирует `task` или `bugfix` change
- **THEN** планирование идёт в обычной сессии без plan-команды

### Requirement: Plan Team Profile File

Поставка SHALL содержать шаблон `.agents/teams/f-stack-plan.team.json` с
`version: 1`, `name: "f-stack-plan"`, `mode: "team"`, `autoApprove: false`,
`language: "en"`, `lead: { "agent": "pi" }` и ролями `explorer`, `writer`,
`doubt`; `folders` ролей пусты. Шаблон без `model` MUST оставаться валидным
JSON по формату Orca Ensemble; проектный team-файл MAY задать `doubt`
модель другого провайдера. Установка с `--with-ensemble` SHALL копировать
оба шаблона — apply и plan.

#### Scenario: Template validation

- **WHEN** тест разбирает `templates/teams/f-stack-plan.team.json`
- **THEN** поля соответствуют TeamSchema, `autoApprove` — false, есть роли
  `explorer`, `writer`, `doubt`

#### Scenario: Install both team files

- **WHEN** выполнен `sh install-skills.sh <project> --with-ensemble`
- **THEN** в проекте есть `.agents/teams/f-stack-apply.team.json` и
  `.agents/teams/f-stack-plan.team.json`

### Requirement: Plan Role Instructions Bind Skills and Prohibitions

Инструкции ролей `explorer`, `writer`, `doubt` SHALL ссылаться на скиллы
`f-*` и указывать формат ответа `PASS / ISSUES / BLOCKED`. Они MUST
запрещать правки кода продукта, commit, push, MR, merge, архив change и
запись в трекер. Инструкция `doubt` MUST запрещать одобрять собственную
работу.

#### Scenario: Role instructions enumerate skills and bans

- **WHEN** тест проверяет `instructions` ролей plan-шаблона
- **THEN** каждая роль ссылается на свои скиллы `f-*` и запрещает правки
  кода и публикацию

#### Scenario: Doubt cannot approve own work

- **WHEN** тест читает инструкцию роли `doubt`
- **THEN** она запрещает одобрять работу, написанную самим ревьюером

### Requirement: Meta Worktree Per Change

Перед стартом plan-команды скилл SHALL создать отдельный worktree
метарепозитория через `orca-cli` (`orca worktree create`) или эквивалентный
запуск `orca-ensemble start --worktree` и запустить `f-stack-plan` в этом
worktree. Все артефакты change SHALL находиться в `openspec/changes/<id>/`
этого worktree; соседние change'и MUST использовать разные worktree;
артефакты MUST NOT записываться в продуктовые репозитории.

#### Scenario: Start plan in a new meta worktree

- **WHEN** пользователь запросил `full` change через Ensemble и Orca
  доступна
- **THEN** создаётся worktree метарепозитория и `f-stack-plan` стартует в
  нём с схемой и id change в запросе

#### Scenario: Separate worktrees for concurrent changes

- **WHEN** два change'я планируются одновременно через Ensemble
- **THEN** каждый стартует в своём worktree метарепозитория

### Requirement: Ensemble Plan Falls Back When Unavailable

Если Orca, Ensemble, `agent-team` или team-файл недоступны, скилл MUST
назвать причину и остаться на обычной сессии планирования; если пользователь
требует именно Ensemble, скилл MUST остановиться.

#### Scenario: Ensemble unavailable

- **WHEN** `orca`, `orca-ensemble`, `agent-team` или шаблон `f-stack-plan`
  отсутствуют
- **THEN** скилл называет причину и не запускает plan-команду

### Requirement: Plan Lead Owns User Dialogue

Лид plan-команды SHALL быть единственным, кто общается с пользователем, и
MUST следовать `f-proposal`/`f-spec`/`f-design`/`f-tasks`. Факты собирает
`explorer`; решения лид предлагает нумерованными вариантами по влиянию
(lplan), а grilling проводит только в спорной ветке.

#### Scenario: Lead asks the owner about decisions

- **WHEN** лиду нужно решение владельца
- **THEN** он предлагает нумерованные варианты по влиянию и не переспрашивает
  уже согласованные решения

### Requirement: Plan Lead Gates Artifacts and Apply

Лид MUST NOT писать артефакты planning change до явного согласия
пользователя («оформи change» или подтверждение брифа команды в
team-режиме); подтверждение брифа — разрешение планирования, но MUST NOT
считаться разрешением Apply. После показа финального плана лид MUST
остановиться и ждать явного «реализуй»; Apply в plan-команде MUST NOT
выполняться; `autoApprove` в team-файле MUST быть `false`.

#### Scenario: Brief confirmation is planning authorization

- **WHEN** пользователь подтверждает бриф plan-команды в team-режиме
- **THEN** лид может писать артефакты planning change и продолжает план без
  второго интервью

#### Scenario: No Apply from plan team

- **WHEN** план готов и показан пользователю
- **THEN** plan-команда останавливается в ожидании явного Apply и не меняет
  код

### Requirement: Plan Member Roles

`explorer` SHALL работать только на чтение и возвращать факты со ссылками,
границами поиска и пробелами. `writer` SHALL писать только артефакты
`openspec/changes/<id>/` по согласованным решениям и MUST NOT изобретать
новые компромиссы и границы.

#### Scenario: Explorer reports facts read-only

- **WHEN** лид поручает `explorer` собрать факты по change'у
- **THEN** он возвращает ссылки, границы поиска и пробелы, не меняя файлы

#### Scenario: Writer records agreed decisions

- **WHEN** лид передаёт `writer` согласованные решения и стадию change'а
- **THEN** `writer` пишет соответствующий артефакт в `openspec/changes/<id>/`

### Requirement: Doubt Loop and OpenSpec Checks

`doubt` SHALL получать артефакт и контракт без рассуждений автора и
адверсариально искать нарушения, скрытые допущения и граничные случаи.
Находки получает `writer` с сохранением контекста; лид классифицирует их,
реальные возвращает на доработку, а смена контракта возвращается
пользователю в `f-proposal`. Число автоматических раундов doubt MUST NOT
превышать трёх, после чего вопрос передаётся владельцу. Готовые артефакты
SHALL проверяться `openspec status`/`validate` перед показом плана.

#### Scenario: Doubt requests rework

- **WHEN** `doubt` нашёл реальное замечание к `specs` или `design`
- **THEN** находка возвращается `writer`, артефакт исправляется в том же
  change и передаётся на повторную проверку

#### Scenario: Contract change goes back to owner

- **WHEN** находка `doubt` меняет согласованный контракт или границу
- **THEN** лид останавливается и возвращает вопрос пользователю в стадии
  proposal

#### Scenario: Artifacts validated before plan is shown

- **WHEN** артефакты change готовы к показу плана
- **THEN** лид проверяет их `openspec status`/`validate` и показывает план
  только после успешной проверки

### Requirement: Plan Team Does Not Implement or Publish

Члены plan-команды MUST NOT менять код продукта, выполнять commit, push,
создавать MR, merge, архивировать change или писать в трекер. Публикация и
реализация остаются вне plan-команды; Apply выполняется отдельной стадией
(обычными субагентами Pi или, по явному выбору, Ensemble-backend Apply).

#### Scenario: Writer finishes artifacts

- **WHEN** `writer` записал `tasks.md` в change
- **THEN** он не коммитит и не запускает Apply, а возвращает результат лиду
