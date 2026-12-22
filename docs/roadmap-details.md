# Материалы к плану развития f-stack

Справочный контекст для будущих changes: подробные варианты, результаты
ранних пилотов, прежние ориентиры и первоисточники. Это **не операционный
статус и не разрешение реализовывать перечисленное**.

Актуальные приоритеты — в [ROADMAP](../ROADMAP.md). План и фактическое
выполнение конкретного изменения — в его OpenSpec change. История выпусков —
в [CHANGELOG](../CHANGELOG.md).

## Как использовать документ

1. Выбрать направление из актуального ROADMAP и прочитать соответствующий
   раздел здесь как исходный контекст, а не как готовое ТЗ.
2. Проверить текущий код, открытые и архивные changes, ADR и результаты
   прошлых проверок. Часть предложенного ниже уже реализована, отложена или
   пересекается с другими направлениями.
3. Согласовать границы и критерии конкретного изменения. Для формального
   изменения завести один change и вести задачи и evidence в нём, не создавая
   здесь второй чек-лист.
4. Обновлять этот файл только когда меняется полезный справочный контекст:
   варианты, ограничения, ссылки и извлечённые уроки. Текущий прогресс сюда
   не переносить.

## Базис и результаты ранних этапов

На момент реорганизации текущая поставка — **0.6.0**: 22 скилла `f-*`,
четыре схемы (`task`, `lite`, `full`, `bugfix`), шесть ролей,
расширение Pi и опциональные Ensemble backend'ы Apply и Plan. Подробности —
в [README](../README.md) и [CHANGELOG](../CHANGELOG.md).

- Переименование в f-stack, базовая методология Direct/Bugfix/Feature и
  первый локальный Bugfix-пилот завершены исторически. Отчёт пилота удалён
  из текущей поставки, но доступен в Git:
  `git show 404fe4e^:docs/bugfix-pilot.md`.
- Первый Feature-пилот был отмечен выполненным в прежнем improvement TODO,
  но его результат ссылался на удалённый `/f-stack-orchestrate`. Это
  историческое свидетельство, а не повторная проверка маршрута 0.6.0.
- Методология оценки зафиксирована в [evaluation.md](evaluation.md).
  Автоматические Agent Evals и расширенные статические проверки остаются
  отдельной работой.
- Ensemble Apply и Plan реализованы и прошли код-ревью, но живые пилоты
  остаются задачами `orca-ensemble-apply` 7.2 и `orca-ensemble-plan` 5.2
  до их фактического выполнения или явного `BLOCKED`.
- Исследование [f-stack-improvement-plan.md](f-stack-improvement-plan.md)
  сохранено как исторический источник вариантов. Его номера задач и прежние
  имена скиллов не являются текущим планом.

## Подробные формулировки направлений

Ниже сохранены расширенные варианты, убранные из краткого ROADMAP. Их
пересечения и актуальный порядок разрешены в ROADMAP; этот раздел нужен,
чтобы при старте change не восстанавливать идеи по памяти.

**7. Единый вход и понятный каталог скиллов.** Развить `f-stack` из выбора
схемы в router для всего процесса: ответить о состоянии change, направить
исследование, диагностику, планирование, Apply, проверку, ревью и публикацию
в нужный скилл. Последовательные запросы выполнять по шагам, останавливаясь
на разрешениях и отсутствующих скиллах. Сохранить отличия f-stack: Direct,
Bugfix без change, TDD, независимое ревью и явные разрешения.

Основными входами оставить `f-stack`, `f-explore`, `f-proposal`, `f-diagnose`,
`f-apply`, `f-verify` и `f-review`. Вспомогательным и необязательным скиллам
рассмотреть `disable-model-invocation: true`, проверив их явный вызов и загрузку
субагентами. Не переименовывать скиллы только ради сортировки: это меняет
команды и ссылки, но не уменьшает поставку. Группировка `core/`, `stages/`,
`extras/` допустима позже для навигации по исходникам; Pi находит вложенные
`SKILL.md` рекурсивно, поэтому сама по себе она список скиллов не сокращает.

Длинные и редкие инструкции переносить в `references/` рядом со скиллом.
Первый кандидат — Ensemble-раздел `f-apply`; также проверить `f-stack-plan`
и `f-verify`. Установщик должен копировать references вместе со скиллом.

**8. Presets OpenSpec.** Добавить opt-in распространение четырёх маршрутов как
presets: `f-stack-task`, `f-stack-lite`, `f-stack-full` и `f-stack-bugfix`.
Preset связывает схему, общие context/rules/operations и при необходимости
lifecycle actions; скиллы по-прежнему устанавливаются отдельно. В потребителях
закреплять коллекцию по SHA и обновлять её осознанным change.

Научить `f_route` и `contract/route.json` создавать change через `--preset`,
сохранив `--schema` для офлайн-установки и совместимости. Сначала проверить
связывание во временном проекте: выбор каждого маршрута, объединение настроек,
обновление SHA и поведение открытых changes. Не использовать `preset extract`
в рабочем репозитории без отдельного решения: команда перемещает настройки
и может переключить существующие changes. Старые CLI и офлайн-окружение должны
получать понятную ошибку или явно выбранный локальный режим, а не молча терять
правила preset.

**9. Обновления и действия на переходах.** Добавить в установщик `--dry-run`
с раздельным отчётом по skills, schemas, roles и extension. Lifecycle actions
использовать только для дискретных действий с подтверждённой потребностью:
проверки пересекающихся changes, связи с тикетом или черновика release notes.
Не заменять ими тесты, независимое ревью, `f_done`, CI и разрешения на
публикацию: actions — инструкции агенту, а не гарантированные gates.

Dedicated store checkouts рассматривать после поддержки stores в расширении:
сейчас оно читает `openspec/changes/<id>/` напрямую. Глобальные скиллы не делать
основной установкой, пока не решена совместимость их единой версии на машине
с закреплёнными по SHA presets разных проектов.

**10. Сначала оценка и согласованность процесса.** Не начинать новые режимы с
увеличения числа скиллов или агентов. После реального Feature-пилота реализовать
задачи 3–4 [исторического плана развития](f-stack-improvement-plan.md): Agent Evals и
статические проверки по уже согласованной [методологии](evaluation.md).
Сначала Outcome, Process и guardrails, затем Quality, и только потом время,
токены и стоимость. Сравнивать WITH/WITHOUT и old/new на одинаковых фикстурах,
модели и окружении; усложнение сохранять только при наблюдаемом выигрыше.

До изменения скиллов устранить расхождения текущих правил. Владельцы:
`f-tasks` — гранулярность задач и RED/GREEN как шаги одной вертикальной задачи;
`f-diagnose` — причина и воспроизведение дефекта; `f-apply` — делегирование
и изоляция; `f-implement` — самопроверка; `f-verify` — доказательство критерия;
`f-review` — независимая оценка diff; схема — зависимости артефактов. Из схем
убрать дублирующиеся подробности orchestration policy. Проверить случаи: простая
задача без лишнего субагента; отсутствие повторной одинаковой проверки;
Explore не подменяет Diagnose; потерянный worker даёт `BLOCKED`; сокращённый
скилл сохраняет guardrails.

**11. Verification как вход в agentic loop.** Разделить проверку до и после
реализации. До Apply для каждого критерия определить реальный способ наблюдения,
команду, окружение, данные и ожидаемый артефакт, запустить baseline на исходной
ревизии; непроверяемый обязательный критерий обозначить `BLOCKED` до длинной
работы. После реализации повторить тот же путь на проверяемой ревизии и приложить
evidence: команду и код выхода, JSON, скриншот, запись UI или фактический файл.
Существование теста и успешная компиляция сами по себе результат не доказывают.

На одном реальном проекте адаптировать `create-verification-skill` как проектный
`verify-<app>`, а не новый универсальный f-скилл: Launch, Doctor, Drive, Evidence,
Cleanup и небольшая Feature Map. Начать с одного важного пользовательского
сценария и существующих CLI/API/UI приложения; не создавать автоматически
несколько файлов на каждый проект. В `f-doctor` проверять verification
capabilities. Поддержка карты со временем должна отличать дрейф harness от
продуктового дефекта и не исправлять продукт под зелёный результат.

Повторяющуюся ошибку сначала переводить в архитектуру, тип, lint, тест, schema
validation, runtime gate или agent-friendly CLI, и только затем в прозу. Это
«обратная пирамида доверия»: код и автоматические проверки → инструкции →
ручное ревью для суждений. Независимое ревью сохраняется. Текст скиллов не
сокращать только по числу слов: сначала удалить дубли действующих механизмов,
затем механические правила превратить в проверки, оставшееся оценивать
абляцией. Полезность `references/`, router и `disable-model-invocation`
проверять теми же evals.

**12. Скиллы и агенты по измеренной необходимости.** После router из пункта 7
уточнить существующие скиллы без создания отдельного скилла на каждый режим:

- `f-explore`: режимы `how` (текущая механика), `why` (Git/ADR/история),
  `teach` (объяснение пользователю); причинный анализ остаётся в `f-diagnose`.
- `f-diagnose`: после двух неудач на одном допущении проверить само допущение,
  после общего лимита — эскалировать.
- `f-proposal`: falsifiable done criterion; Explorer подключать при реальной
  нехватке фактов, а не обязательно для маленькой задачи.
- `f-design`: usage sketch для потребителя и opt-in prototype для спорной
  развилки; не дублировать сценарии `f-spec` без технической необходимости.
- `f-tasks`: до Apply проверять исполнимость проверок; `f-tdd`: при хрупком
  тесте допускать реальный CLI/browser/executable check на том же поведении.
- `f-review` и `f-doubt`: значимые findings подтверждать воспроизведением,
  непроверенные оставлять гипотезами; cross-model — для рискованных изменений.
- `f-retro`: сохранять только долговечные уроки, которые изменят будущую работу;
  одноразовые SHA, версии и инциденты не превращать в правила.

Роль не означает обязательный отдельный процесс. Простую задачу вести в основной
сессии с самопроверкой и независимым ревью; свежего Implementer подключать для
изоляции или широкой задачи, отдельного Verifier — для интеграции, нескольких
репозиториев и высокого риска. Для исполнителя использовать стабильный отчёт:
`Status`, `Revision`, `Changed paths`, `Checks and evidence`, `Unverified`,
`Scope deviations`, `Review status`. Координатор сверяет отчёт с реальными diff,
OpenSpec и проверками. Для делегированного Apply добавить матрицу
`task → changed paths → verify → review → gaps`, а не только счётчик `N/M`.
Модели выбирать по измерениям и бюджету роли; `f-doctor` проверяет доступность
model IDs; скрытый downgrade запрещён. Новых постоянных ролей не добавлять.

**13. Эмпирическое проектирование и дорогие режимы по запросу.** Для спорной
архитектуры сначала usage sketch или небольшой throwaway prototype в `/tmp`
либо отдельном worktree, затем зафиксировать решение. Неожиданные параметры,
workaround-слои и новое разделяемое состояние — сигнал пересмотреть форму,
а не дотягивать её защитными проверками. Подробный письменный план не должен
заменять дешёвую проверку формы решения.

Arena — только opt-in: заранее 3–6 критериев, одинаковый brief, изолированные
worktree, независимый judge, выбор базы и перенос сильных идей, затем общая
проверка. Не применять для обычных задач. Параллельность и cross-model review
оправдывать риском и наблюдаемым выигрышем, а не количеством агентов.

**14. Автоматизация только проверенного цикла.** Добавить производный
`f_status(format="json")` для оркестрации и retro без второго журнала состояния;
манифест скиллов для installer/doctor/tests вместо повторения списка имён;
`must-trigger` и `must-not-trigger` для каждого нового hook/gate. Для длительных
автономных прогонов рассмотреть append-only decision log со ссылками на evidence,
но не вводить `decisions.tsv` для каждой маленькой задачи и не дублировать
OpenSpec state.

Benny-подобные автоматизации отложить. Для Redmine/Orca сначала рассмотреть
read-only классификацию, дедупликацию и воспроизведение с before/after evidence:
immutable source coordinates, один publisher, workers без publish credentials,
fail closed. Исправление, draft PR, merge и deploy остаются в текущих границах
разрешений f-stack. Формальную верификацию применять адресно к concurrency,
state machines и дорогим инвариантам, обязательной для всех изменений не делать.
Не переносить swarm по умолчанию, автоматические commit/PR/merge, универсальные
TypeScript/comment-правила и обязательный абстрактный plan-review.

**15. Revision-bound Apply и безопасные tools расширения.** После основных
доработок связать Apply и evidence с конкретными версиями плана, задачи и diff.
Сейчас `approved` не зависит от hash `tasks.md`, `TaskEvidence.version` —
необязательная свободная строка, а последующая правка кода не делает verify/review
устаревшими. Предварительная модель evidence: `taskHash`, `planHash`,
`codeRevision`, `diffHash`, `verified`, `review`, `status: current|stale`.
Изменение proposal/spec/design/tasks отзывает Apply; изменение текста задачи
или acceptance criteria — её evidence; изменение кода после verify/review
помечает evidence `stale`; повторный Apply очищает недействительные записи;
checkbox принимается только для `current`. Revision hash подтверждает версию,
но не независимость ревьюера. Решение оформить через отдельный ADR.

Для `f_route` и `f_done` задать `executionMode: "sequential"`, поскольку они
изменяют общее состояние. `f_status` перевести на `outputSchema` и
`structuredContent`, `f_done` — на структурированный evidence envelope; read-only
tools получают `annotations.readOnlyHint`, ошибки CLI — `isError: true` с details.
В headless-режиме без `ctx.hasUI` не выбирать первую схему автоматически:
останавливаться до явно переданного маршрута, сохраняя select в TUI/RPC.
Добавить тесты: параллельные `f_done` не теряют evidence; изменение плана
отзывает Apply; изменение задачи или кода делает evidence устаревшим; повторный
Apply не сохраняет старые доказательства; headless без схемы не создаёт change.

**16. Read-only status projection и следующее действие.** Построить единую
проекцию `OpenSpec snapshot → cached projection → widget / f_status / optional
web UI`, не вводя второго источника состояния. Добавить coalesced refresh,
generation guard против поздних async-ответов и last-known snapshot с
`stale/error` вместо исчезновения виджета при временном сбое CLI. Обновляться
по OpenSpec-relevant событиям, без неограниченного polling.

Использовать нативные `planningHome`, `changeRoot`, `artifactPaths`, `nextSteps`,
`isPlanningComplete`/`isComplete` из `openspec status --json`, а для задач —
`sourcePath`, `line`, `done`, `progress` из `openspec instructions apply --json`.
Собственный Markdown-парсер оставить только для проверки конкретной mutation
чекбокса. Это также заменит жёсткий путь `openspec/changes/<id>/tasks.md` при
поддержке stores. Разделить selected change, прочитанный snapshot и UI settings:
чтение чужого proposal не переключает активный change. Показывать не только
прогресс, но следующее действие и владельца: `waiting for user`, `blocked`,
`review`, `merge/QA`. Каноничным выводом для Orca остаётся текстовый `f_status`.

**17. Declarative core и пакетная поставка.** Сохранить pure `f-stack-core.ts`
и разделить ответственность: core (route/gates/evidence/projection), OpenSpec
adapter (CLI и resolved paths), Pi layer (tools/commands/events/UI). Команды
OpenSpec описывать декларативной таблицей `action → read/write → argv →
permission requirement`. Тесты называть через процессные инварианты:
`apply-stops-when-plan-changes`, `review-evidence-stales-after-source-edit`,
`archive-requires-current-review`, `headless-route-requires-explicit-schema`.

Отдельно оценить генерацию resources по установленному OpenSpec CLI с версионным
cache и заморозкой набора на сессию: не дублировать официальные skills, не
расходиться с CLI и сохранять prompt-cache. Рассмотреть `package.json` с
`pi.extensions` и `pi.skills`, но миграцию установщика не смешивать с этим
изменением: schemas, roles, Orca teams и presets обновляются по своим правилам.
Полную замену system prompt и собственный execution engine не переносить.

**18. Revision-aware скиллы и coherence checks.** В `f-review` и `f_done`
сверять, что `code-review.md` и verdict относятся к одной версии плана и diff;
схему `deep` и отдельный `plan-review.md` не возвращать. Перед созданием change
в `f-stack`/`f-explore` проверять active/archive на пересечения, stale, broken,
obsolete и cross-proposal conflicts. Reverse specification сначала вести в
scratch вне `openspec/`; переносить в `openspec/specs/` только после проверки
actual code и подтверждения пользователя.

Сохранить role boundaries: planner пишет только planning artifacts, reviewer
не имеет write tools, worker не меняет OpenSpec evidence напрямую. Для отчётов
использовать стабильный envelope `status / data / diagnostics / nextSteps`.
Repair loop остаётся ограниченным тремя раундами, потерянный worker не
считается завершённым. Не создавать отдельный project ledger для каждого
действия и не устанавливать одновременно несколько routers/gates: обработчики
Pi могут влиять друг на друга.

**19. Опциональный web dashboard.** Добавлять только после доказанной
потребности и отдельно от основного расширения: read-only file/API;
`unknown`, `unverified`, `unreadable` вместо ложных нулей; cache привязан к
workspace и очищается при смене workspace; archive загружается явно; число changes,
spec files, timeout и concurrency ограничены. Web UI не получает write/exec
permissions ради статуса. Не добавлять Effect-стек или собственный web-server
в core без отдельного обоснования.

## Связанные исследования

- [Методология оценки](evaluation.md) — действующие правила сравнения и
  guardrails для evals.
- [Историческое исследование направлений](f-stack-improvement-plan.md) —
  inverted pyramid доверия, deterministic guardrails, Gardener/no-prose,
  варианты внедрения проверок в проекты.
- [Эксперимент Orca Bugfix](orca-bugfix-process-experiment.md) — протокол
  парного сравнения; пустая таблица не считается результатом.
- [Процессы](workflows.md), [методология](methodology.md) и
  [решения по переработке](redesign-decisions.md) — действующие ограничения
  и ранее согласованные решения.

## Источники для углубления

| Тема | Первичные источники и где искать механику |
| --- | --- |
| Надёжный loop и verification-first | [Loops You Can Trust](https://poteto.fyi/en/articles/loops-you-can-trust/), [Verification is the entrypoint](https://x.com/poteto/status/2109436202554372476), [principle-prove-it-works](https://github.com/cursor/plugins/blob/main/pstack/skills/principle-prove-it-works/SKILL.md) |
| Проектный verification skill | [create-verification-skill](https://github.com/cursor/plugins/blob/main/pstack/skills/create-verification-skill/SKILL.md), [feature-map example](https://github.com/cursor/plugins/tree/main/pstack/skills/create-verification-skill/references/feature-map-example), [maintain-verification-skill](https://github.com/cursor/plugins/blob/main/pstack/skills/maintain-verification-skill/SKILL.md) |
| Меньше прозы, больше ограничений | [Inverse pyramid](https://x.com/poteto/status/2111133080526495985), [Audit agent-facing text](https://x.com/poteto/status/2128595523787431957), [Guide to pstack Pt. 1](https://poteto.fyi/en/articles/the-complete-guide-to-pstack-pt-1/) |
| Router и progressive disclosure | [pstack README](https://github.com/cursor/plugins/blob/main/pstack/README.md), [poteto-mode](https://github.com/cursor/plugins/blob/main/pstack/skills/poteto-mode/SKILL.md), [poteto-mode guide](https://github.com/cursor/plugins/blob/main/pstack/docs/guide/02-poteto-mode.md) |
| How / Why / Teach | [Understand guide](https://github.com/cursor/plugins/blob/main/pstack/docs/guide/03-understand.md), [how](https://github.com/cursor/plugins/blob/main/pstack/skills/how/SKILL.md), [why](https://github.com/cursor/plugins/blob/main/pstack/skills/why/SKILL.md), [teach](https://github.com/cursor/plugins/blob/main/pstack/skills/teach/SKILL.md) |
| Планирование кодом и Arena | [Guide to pstack Pt. 2](https://x.com/poteto/status/2097732320606507506), [Design guide](https://github.com/cursor/plugins/blob/main/pstack/docs/guide/04-design.md), [architect](https://github.com/cursor/plugins/blob/main/pstack/skills/architect/SKILL.md), [arena](https://github.com/cursor/plugins/blob/main/pstack/skills/arena/SKILL.md) |
| TDD и воспроизводимые findings | [tdd](https://github.com/cursor/plugins/blob/main/pstack/skills/tdd/SKILL.md), [interrogate](https://github.com/cursor/plugins/blob/main/pstack/skills/interrogate/SKILL.md), [swarm](https://github.com/cursor/plugins/blob/main/pstack/skills/swarm/SKILL.md) |
| Длительные прогоны и audit trail | [show-me-your-work](https://github.com/cursor/plugins/blob/main/pstack/skills/show-me-your-work/SKILL.md), [log.sh](https://github.com/cursor/plugins/blob/main/pstack/skills/show-me-your-work/scripts/log.sh), [setup-pstack](https://github.com/cursor/plugins/blob/main/pstack/skills/setup-pstack/SKILL.md) |
| Внешние автоматизации и fail closed | [Benny README](https://github.com/cursor/plugins/blob/main/pstack/automations/benny/README.md), [FOR_AGENTS](https://github.com/cursor/plugins/blob/main/pstack/automations/benny/FOR_AGENTS.md), [triage](https://github.com/cursor/plugins/blob/main/pstack/automations/benny/skills/triage-issue-reports/SKILL.md), [reproduce-and-fix](https://github.com/cursor/plugins/blob/main/pstack/automations/benny/skills/reproduce-and-fix-issues/SKILL.md) |
| Формальная верификация по необходимости | [create-formal-verification-skill](https://github.com/cursor/plugins/blob/main/pstack/skills/create-formal-verification-skill/SKILL.md), [statechart](https://github.com/cursor/plugins/blob/main/pstack/skills/statechart/SKILL.md) |
| Revision-bound review и sandbox | [pi-openspec-x source](https://github.com/xzzpig/pi-extensions/tree/f0dd8652eeb4b8ccc47208c13f0e31325e01e9af/packages/pi-openspec-x), [plan-review-tool.ts](https://github.com/xzzpig/pi-extensions/blob/f0dd8652eeb4b8ccc47208c13f0e31325e01e9af/packages/pi-openspec-x/src/plan-review-tool.ts), [sandbox-profiles.ts](https://github.com/xzzpig/pi-extensions/blob/f0dd8652eeb4b8ccc47208c13f0e31325e01e9af/packages/pi-openspec-x/src/sandbox-profiles.ts) |
| Gates и sequential evidence | [pi-openspec-gate npm tarball](https://registry.npmjs.org/@aemonge-dev/pi-openspec-gate/-/pi-openspec-gate-1.18.0.tgz), [total-design completion gates](https://github.com/eliot-ye/plugin-total-design/blob/8aa31e6a0bf2bf6d107efc0d5dcaa4ef7a909733/skills/td-apply/references/completion-gates.md), [respecpow](https://registry.npmjs.org/respecpow/-/respecpow-1.0.0.tgz), [@specpow/framework](https://registry.npmjs.org/@specpow/framework/-/framework-0.9.1.tgz) |
| Declarative core и tool discipline | [pi-workbench openspec-core.js](https://github.com/Brom95/workbench/blob/893643ce86894f09b9b751b293ab7ac06a6e67f1/units/workbench/openspec-core.js), [lagune tools](https://github.com/wellwelwel/lagune/blob/d3a145bc662e99b221360a5f80316f03d301c554/src/mcp/tools.ts), [omp-opsx-addon index.ts](https://cdn.jsdelivr.net/npm/@genee/omp-opsx-addon@0.29.0/index.ts) |
| TUI status projection | [pi-openspec-status extension](https://github.com/mattoopie/pi-openspec-status/blob/dd0a460c190c9d0724fba33d3cf75e6d6b7c56f7/extension/index.ts), [openspec.ts](https://github.com/mattoopie/pi-openspec-status/blob/dd0a460c190c9d0724fba33d3cf75e6d6b7c56f7/extension/openspec.ts), [widget.ts](https://github.com/mattoopie/pi-openspec-status/blob/dd0a460c190c9d0724fba33d3cf75e6d6b7c56f7/extension/widget.ts) |
| Web dashboard и selection | [pi-openspec-status-web](https://github.com/diniket/pi-openspec-status/tree/10a912c3ac2f6a7e1e0056119764c7242bd8042c), [Aurum extension](https://github.com/aurum-harness/aurum-harness/blob/b27bcf412cbfb939bffe2101c519a84734d95f78/packages/openspec/src/extension.ts), [selection service](https://github.com/aurum-harness/aurum-harness/blob/b27bcf412cbfb939bffe2101c519a84734d95f78/packages/openspec/src/openspec/services/openspec-selection.ts) |
| Coherence и reverse specs | [BlackBelt spec-coherence-check](https://github.com/BlackBeltTechnology/pi-agent-dashboard/blob/develop/packages/openspec-workflow/.pi/skills/spec-coherence-check/SKILL.md), [pre-scaffold check](https://github.com/BlackBeltTechnology/pi-agent-dashboard/blob/develop/packages/openspec-workflow/.pi/skills/pre-scaffold-openspec-coherence-check/SKILL.md), [reverse-spec-from-code](https://github.com/BlackBeltTechnology/pi-agent-dashboard/blob/develop/packages/openspec-workflow/.pi/skills/reverse-spec-from-code/SKILL.md) |
| Pi API для реализации | [Extensions](https://pi.dev/docs/extensions), [Packages](https://pi.dev/docs/packages) |
| Сравнение agent workflows | [I Tested 4 Codex Frameworks](https://www.youtube.com/watch?v=-LODwSuymII), [pstack Full Guide](https://www.youtube.com/watch?v=UXcMa3fOHXk), [Poteto Mode + Claude Code](https://www.youtube.com/watch?v=VXTpCssys10) |

По первым двум видео доступны только фрагменты транскрипта, по третьему —
публичное описание; остальные переданные ролики не удалось получить из-за
rate limit. При использовании их в конкретном change сначала дочитать источник.
Прямой X был недоступен; содержание постов проверено по публичным компиляциям
poteto.fyi со ссылками на исходники. Не считать это полным аудитом всех скиллов
и playbooks pstack.

Для `omp-opsx-addon` и `pi-openspec-gate` заявленные GitHub-репозитории были
недоступны, поэтому изучены фактические npm tarballs. `respecpow` и
`@specpow/framework` изучены по compiled `dist`, а не полному TypeScript source.
Полной автоматической invalidation evidence после произвольной правки внешние
пакеты не дают: пункт 15 — собственное архитектурное решение, а не готовый
переносимый механизм.

## Прежние ориентиры за пределами первого выпуска

- **f-doctor** — отдельная проверка окружения по запросу. Различать
  установку и доступность в сессии (например, FFF), версию и наличие данных
  (например, графа Graphify). Показать запасной инструмент. Проверять новые
  версии по запросу; без сети — «не проверено». Не устанавливать и не обновлять.
- **Аудиты проекта** — начать с производительности. Сравнивать один сценарий
  на сопоставимых версиях данных и окружения. В отчёте: ревизия, базовый
  и текущий замеры, отклонение, подтверждение, рекомендация, критерий проверки.
  Первый прогон задаёт базу. Исключить дубли, согласовать кандидатов в тикеты
  до записи в трекер. Для периодических запусков после пилота рассматриваем
  Orca Bots. Расписание задаёт внешнее окружение; аудит можно запустить вручную
  без Orca. Собственный планировщик не разрабатываем.
- **Ponytail** пока оставляем установленным, но не включаем в зависимости
  f-stack. На одинаковых задачах сравнить работу
  с активным режимом и без него: лишние изменения, качество проверок, стоимость.
  Refactor объединяет дисциплину после GREEN (Larchanka), упрощение итогового
  diff (Lucas Meijer) и минимальное достаточное решение (Ponytail).

Это ориентиры развития, а не второй список задач. Работу по конкретному
изменению ведём по [правилам методологии](methodology.md) в OpenSpec.

Этот раздел сохранён как контекст прежних решений. Он не описывает текущий
статус: например, `f-doctor` уже входит в поставку. Проверяйте README и
текущий код перед использованием этих ориентиров.
