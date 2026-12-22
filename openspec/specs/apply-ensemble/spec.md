# apply-ensemble Specification

## Purpose

Выполнение Apply согласованного OpenSpec change через Orca Ensemble: выбор backend'а, передача задач, единственный человеческий гейт, границы разрешений и изоляция рабочего дерева.

## Requirements

### Requirement: Apply Chooses an Execution Backend

Перед первой задачей Apply координатор SHALL определить backend: субагенты Pi или Orca Ensemble. По умолчанию используется Pi; Ensemble выбирается только когда пользователь запросил его или координатор работает в терминале Orca и доступны Orca, плагин и `agent-team`. Если Orca, плагин или `agent-team` недоступны, координатор MUST назвать причину и остаться на субагентах Pi, а если пользователь требует именно Ensemble — остановиться.

#### Scenario: No Orca available

- **WHEN** координатор запускает Apply вне Orca или команда `agent-team` недоступна
- **THEN** координатор использует субагентов Pi и не запускает сессию Ensemble

#### Scenario: Explicit Ensemble request

- **WHEN** пользователь выбрал Ensemble для Apply, а координатор работает в терминале Orca
- **THEN** координатор становится lead сессии Ensemble и ведёт задачи через `agent-team`

### Requirement: Task Brief References Change Artifacts

Задача, переданная члену Ensemble, MUST содержать ссылку на `openspec/changes/<id>/` (`specs`, `design.md`, `tasks.md`, связанные ADR), границы, зависимости и критерий проверки, и MUST NOT пересказывать артефакты вместо ссылки. Идентификатор задачи Ensemble SHALL быть привязан к номеру и названию строки `tasks.md`, чтобы доска и отчёт сопоставлялись однозначно. Бриф уровня change SHALL передавать готовый список задач из `tasks.md`, а не новую декомпозицию.

#### Scenario: Brief for one task

- **WHEN** координатор передаёт задачу 2 из `tasks.md`
- **THEN** бриф содержит номер и название задачи, ссылку на артефакты change, границы, зависимости и проверку, а id задачи Ensemble сопоставлен с задачей 2

#### Scenario: External delegation start

- **WHEN** координатор вне Orca запускает `orca-ensemble start --mode delegation` для согласованного change
- **THEN** запрос содержит ссылку на change и готовый список задач, а лид не переопределяет план

### Requirement: Team Profile File

Поставка SHALL содержать шаблон team-файла `.agents/teams/f-stack-*.team.json` с lead (`agent: pi`, роль координатора) и ролями `implementer`, `verifier`, `reviewer`, `debugger`: `folders: []`, инструкции ролей ссылаются на скиллы `f-*` и запрещают commit, push, MR, merge, архив и запись в трекер, `autoApprove: false`. Модели и `effort` из профилей `docs/workflows.md` переносятся в поля роли при необходимости; шаблон без `model` MUST оставаться валидным JSON по формату Orca Ensemble.

#### Scenario: Team file structure

- **WHEN** шаблон team-файла проверяется тестом
- **THEN** файл содержит lead с агентом, роли f-stack, `autoApprove: false` и запрет commit, push, MR, merge, архива и записи в трекер в инструкциях членов

### Requirement: Single Human Gate for Apply

Запуск сессии Ensemble MUST происходить только после явного разрешения пользователя на Apply по показанному плану. В `team`-режиме подтверждение брифа пользователем в той же сессии SHALL считаться этим разрешением и MUST NOT требовать второго интервью. Координатор MUST NOT подтверждать бриф за пользователя, а team-файл f-stack MUST NOT включать `autoApprove: true` по умолчанию.

#### Scenario: Team brief confirmation

- **WHEN** пользователь выполнил `/f-stack apply` по показанному плану и работает с координатором-лидом в одной сессии
- **THEN** подтверждение брифа пользователем одновременно является разрешением Apply, повторный вопрос не задаётся

#### Scenario: No confirmation without approval

- **WHEN** Apply не разрешён пользователем
- **THEN** сессия Ensemble не запускается, задачи change не начинают выполняться

### Requirement: Ensemble Board Is Execution Telemetry

Статус задачи `done` на доске или в отчёте Ensemble MUST NOT быть основанием для отметки чекбокса в `tasks.md`. Чекбокс отмечается только после `f-verify` и одобренного `f-review` версии этой задачи по правилам `f-apply`. Встроенный раунд взаимного ревью Ensemble SHALL считаться черновой самопроверкой и MUST NOT заменять независимое ревью `f-review`.

#### Scenario: Board done before verification

- **WHEN** член Ensemble сообщил `done`, но `f-verify` или `f-review` этой версии ещё не записаны
- **THEN** чекбокс в `tasks.md` не отмечается, задача остаётся открытой

### Requirement: Review Findings Return to the Same Executor

Замечания `f-review` SHALL возвращаться тому же члену Ensemble, который выполнял задачу, с сохранением его контекста. Число автоматических раундов ревью MUST NOT превышать трёх, после чего вопрос передаётся пользователю.

#### Scenario: Review requests changes

- **WHEN** `f-review` вернул `CHANGES_REQUESTED` по задаче
- **THEN** замечания передаются тому же исполнителю, а после исправления проверки и ревью повторяются на новой версии

### Requirement: Publication Stays with the Coordinator

Члены Ensemble MUST NOT выполнять commit, push, создание MR, merge, архивацию change и запись в трекер. Эти действия выполняет координатор через `f-pr` только по явному разрешению пользователя.

#### Scenario: Member must not commit

- **WHEN** член Ensemble завершил задачу с изменениями в рабочем дереве
- **THEN** он не делает commit и push, а возвращает результат координатору

### Requirement: Worktree Isolation

На change на репозиторий SHALL создаваться одна worktree, переиспользуемая последовательными задачами; она создаётся через `--worktree` или уже существующий путь change-worktree. Параллельные задачи одного репозитория MUST запускаться в отдельных worktree и сессиях, потому что члены Ensemble работают в checkout лида, а `claim` — рекомендация, а не изоляция.

#### Scenario: Parallel tasks in one repository

- **WHEN** две задачи одного репозитория объявлены независимыми
- **THEN** каждая получает отдельную worktree и сессию, результаты сводятся координатором
