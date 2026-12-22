# apply-gates Specification

## Purpose

Детерминированный мост между OpenSpec и Orca Ensemble и машинные гейты расширения Pi: обмен без ручного переноса, защита `tasks.md` и границ разрешений, проверяемость без запущенной Orca.

## Requirements

### Requirement: Deterministic Bridge Script

В составе `f-apply` MUST быть скрипт, который собирает payload'ы brief и delegate из `tasks.md` и артефактов change, вызывает `orca-ensemble` и `agent-team` с `--json`, разбирает отчёт и привязывает статусы к строкам `tasks.md`, возвращая код выхода и машинно-читаемый результат. Скрипт MUST быть идемпотентным: повторный запуск не создаёт дубли задач и сессий. При недоступности Orca или отсутствии сессии он SHALL возвращать `BLOCKED` с причиной и MUST NOT менять `tasks.md`.

#### Scenario: Repeated sync

- **WHEN** скрипт синхронизации запущен дважды подряд на одном change
- **THEN** второй запуск не создаёт новых задач и сессий и возвращает тот же привязочный результат

#### Scenario: Orca unavailable

- **WHEN** сокет Orca или CLI недоступны во время запуска
- **THEN** скрипт завершается с явным `BLOCKED` и не меняет `tasks.md`

### Requirement: Per-Task Checkbox Gate

Расширение Pi MUST блокировать отметку чекбокса задачи в `tasks.md`, пока для этой задачи нет записанного результата `f-verify` и одобренного `f-review` её версии. Гейт SHALL быть позадачным, а не общим флагом сессии, и MUST NOT считать статус доски Ensemble доказательством проверки. Состояние гейта SHALL храниться в существующем состоянии расширения или в артефактах change, без нового файла состояния в репозитории.

#### Scenario: Ensemble done without review evidence

- **WHEN** задача отмечена `done` в отчёте Ensemble, но для неё нет записи verify и одобренного review
- **THEN** расширение блокирует правку `tasks.md`, добавляющую отмеченный чекбокс, и называет причину

#### Scenario: Verified and reviewed task

- **WHEN** для задачи записаны `f-verify` и одобренный `f-review` её версии
- **THEN** расширение разрешает отметить соответствующий чекбокс

### Requirement: Publish Commands Require Recorded Permission

Расширение Pi SHALL блокировать команды commit, push, создания MR, merge и архива, пока в состоянии сессии не записано явное разрешение пользователя на соответствующее действие. Блокировка MUST действовать и в сессии, где работает Ensemble-координатор. Архив дополнительно SHALL подчиняться существующим проверкам `archiveBlocker`.

#### Scenario: Commit without permission

- **WHEN** агент выполняет `git commit` после Apply без отдельного разрешения пользователя
- **THEN** расширение блокирует команду и просит явное разрешение через `f-pr`

#### Scenario: Commit with permission

- **WHEN** пользователь явно разрешил коммит в согласованных границах
- **THEN** разрешение записывается и команда commit выполняется

### Requirement: Fake Ensemble Contract Tests

Тесты SHALL проверять мост и гейты на фейковом Ensemble или CLI без запуска Orca: маппинг задач, идемпотентность, `BLOCKED` при недоступности, позадачный чекбокс-гейт и запрет публикации. Тесты MUST запускаться штатными `test/*.sh` без Orca, плагина и сети.

#### Scenario: Tests run without Orca

- **WHEN** запускаются штатные тесты репозитория без запущенной Orca
- **THEN** тесты моста и гейтов проходят на фейковом Ensemble

### Requirement: Doctor Reports Ensemble Availability

`f-doctor` SHALL сообщать доступность Orca, плагина и сокета `~/.orca-ensemble`, `agent-team` и `orca-ensemble` как отдельные проверки, не устанавливая и не обновляя их. Отсутствие любого из них SHALL показываться как запасной путь через субагентов Pi, а не как ошибка установки f-stack.

#### Scenario: Ensemble components missing

- **WHEN** `f-doctor` запущен на машине без Orca или без плагина Ensemble
- **THEN** отчёт показывает недоступные компоненты Ensemble и не считает это ошибкой установки f-stack
