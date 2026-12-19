# Orca Bots: практики использования и автоматизация рабочего проекта AECA

Дата: 2026-12-18. Цель — обобщить, как сообщество и документация Orca используют Bots, и сопоставить это с текущим состоянием рабочего проекта `aeca-meta-front` и уже настроенными ботами на `work_windows`. Дополняет [исследование code-review ботов](orca-code-review-bots-research.md), не повторяя его.

> **Вывод.** Публичные практики сходятся к одной схеме: один бот = одна работа; `SOUL.md` короткий (роль, как работает, запреты), процедура в skill, состояние в Items и памяти; по умолчанию read-only отчёт; запись и публикация только после решения человека; тяжёлая работа уходит worker в отдельный worktree; расписания дешёвые за счёт precheck и тихого выхода. На `work_windows` уже работает самая зрелая часть этой схемы: ночной разбор багов Redmine, недельная проверка зависимостей и одноразовые напоминания по MR. Главные пробелы проекта не в ботах, а в отсутствии регулярных отчётов по GitLab MR и пайплайнам, OpenSpec, здоровью репозитория, расхождению `aeca-common` и документации.

## 1. Что Orca даёт из коробки

Официальная модель: бот берёт работу из чата, Slack, GitHub, Linear или расписания, выполняет её на вашем компьютере вашим агентом (Claude Code, Codex, Pi и другие поддерживаемые), отвечает там, где спросили, и ждёт человека в **Needs you**, когда нужно решение. [Bots quickstart](https://orca.dev/docs/bots)

### 1.1. 24 шаблона и 8 разобранных сценариев

На странице [Bot use cases](https://orca.dev/docs/bots/use-cases) разобраны 8 работ: баг из Slack, триаж Linear, наблюдение за CI, стендап по расписанию, ревью PR, черновик release notes, сверка документации с кодом, webhook деплоя. В таблице ниже — остальные шаблоны из тех же 24.

| Шаблон | Что делает | Когда отчитывается |
| --- | --- | --- |
| Bug investigation | Воспроизводит баг в worktree, находит причину, спрашивает перед фиксом, затем worker чинит и открывает PR | По запросу |
| Pull request review | Рискованные изменения и отсутствующие тесты с file/line; не комментирует GitHub без разрешения | По запросу |
| CI failures | Объясняет падение и говорит, flaky это или настоящее; для настоящего спрашивает перед fix worker | Когда check упал |
| Security check | Ищет утёкшие секреты, injection, отсутствие авторизации, небезопасные дефолты | По понедельникам и при merge PR |
| Dependency updates | Устаревшие и уязвимые пакеты, сначала отчёт; PR по группам после согласия | По понедельникам в 9:00 |
| Release readiness | Failing checks, PR без ревью, открытые блокеры | Утром по будням |
| Release notes | Читает смерженные PR и пишет заметки для релиза | По запросу |
| Docs upkeep | Сверяет недавно смерженные PR с документацией и печатает несоответствия | По средам в 10:00 |
| Unreviewed agent work | Завершённая работа агентов без ревью и PR | По будням в 9:00 |
| Workspace cleanup | Список завершённых и брошенных workspace; удаляет только выбранные | По пятницам в 16:00 |
| Остальные | Bug report intake, GitHub issue triage, Support triage, Feedback digest, Backlog cleanup, Incident notes, On-call handoff, Replies you owe, Email digest, Meeting prep, Project briefing, Spec drafting, Daily standup notes | По расписанию или событию |

Расписания шаблонов по умолчанию выключены, их включают после выбора репозитория или канала. [Bot use cases](https://orca.dev/docs/bots/use-cases)

### 1.2. Автоматизации: что подтверждено документацией

- `--trigger` принимает `hourly`, `daily`, `weekdays`, `weekly`, cron и RRULE; в RRULE допустимы `FREQ=HOURLY|DAILY|WEEKLY`, `BYDAY` (weekly), `BYHOUR` (daily/weekly), `BYMINUTE`; `INTERVAL` и `COUNT` отклоняются. `--timezone <tz>` задаёт IANA-пояс. [Scheduled automations](https://orca.dev/docs/cli/automations)
- `--disabled` при создании — штатный способ сначала настроить и проверить. `--precheck <command>`: код 0 продолжает, любой другой исход, ошибка или таймаут (`--precheck-timeout`, по умолчанию 60 с) пропускают запуск; пропуски видны в истории как `skipped_precheck`. Ручной `orca automations run` **обходит** precheck — это документацией названо способом проверить автоматизацию. [Scheduled automations](https://orca.dev/docs/cli/automations)
- `--reuse-session` продолжает предыдущую сессию, иначе каждый запуск новая; `--extra-agent-args` принимает только опции модели/усилия (и `--add-dir` у Claude, `--model`/`--thinking` у Pi), поэтому с `--reuse-session` не сочетается. [Scheduled automations](https://orca.dev/docs/cli/automations)
- `--project` и `--host` выбирают проект и машину; без них берётся рабочее дерево или папка из текущего каталога. [Scheduled automations](https://orca.dev/docs/cli/automations)
- События (`--on`) зависят от добавленных коннекторов. [Bots quickstart](https://orca.dev/docs/bots), [Bot connectors](https://orca.dev/docs/bots/connectors)

Локальное состояние `work_windows` показывает, что в этой версии Orca также есть одноразовые отложенные запуски: у трёх автоматизаций `rrule` пуст, а задано `once.by` (см. раздел 6). В документации CLI эта форма не описана, поэтому это наблюдение, а не документированный контракт.

### 1.3. Фоновые задачи бота и ограничения по машине

- **Look around** — несколько раз в день читает, что ждёт вас в Slack, Linear, GitHub и проектах, и кладёт шаги в **Suggestions**; по документации это read-only и только для ботов на Claude Code или Codex, расписание по умолчанию 4 часа с 8:00 до 20:00 по будням, отключается в настройках бота. [Bots quickstart](https://orca.dev/docs/bots)
- **Memory upkeep** — раз в сутки после 3:00, если прошёл день с новыми чатами, наводит порядок в памяти; инструментов не имеет, изменения `MEMORY.md` можно посмотреть и откатить кнопкой **Undo**. [Bots quickstart](https://orca.dev/docs/bots)
- Бот живёт в одном каталоге на одном компьютере. Расписание идёт, пока компьютер бота бодрствует и онлайн. На macOS и Linux локальные чаты ботов могут переживать перезапуск Orca, а на Windows и на удалённых хостах чаты заканчиваются вместе с приложением. [Bots quickstart](https://orca.dev/docs/bots), [Bot use cases](https://orca.dev/docs/bots/use-cases)

## 2. Коннекторы и способы разбудить бота

| Коннектор | Как спрашивают | От чьего имени действует | События-триггеры |
| --- | --- | --- | --- |
| Slack | `@бот` в канале или ЛС | Самостоятельное Slack-приложение бота | Упоминания, сообщения в выбранных каналах |
| Discord | `@Orca` или `@Orca <handle>` | Приложение Orca | Упоминания, сообщения |
| Telegram | ЛС или упоминание в группе | Своё Telegram-бот-приложение | — |
| Feishu/Lark | ЛС или упоминание в группе | Своё приложение | — |
| iMessage | Сообщение через Messages на Mac | Адрес Messages | — |
| GitHub | Упоминание в issue/PR, как написано в строке **How to ask** | Ответы в ветке — приложение Orca; остальное (push, review, labels) — вы своим `gh` | Новые issue/PR, push, комментарии, review, review request, метки, CI pass/fail, конфликты, merge, deploy, security alert, завершённый workflow run |
| Linear | `@Orca <handle>` в issue или метка `bot:<handle>` | Ответы в ветке — Orca; остальное — вы | Назначение, упоминание, новая issue, перемещение |
| Google | Не место для вопроса; будит по новой почте и событиям календаря | Вы в Gmail, Calendar, Drive, Docs, Sheets | Новая почта, скорое событие |
| Webhooks | HTTP-вызов URL автоматизации | Своей личности нет | `webhook.call` |
| Composio, MCP | MCP-инструменты, добавленные боту отдельно | Учётные данные хранит Composio или Orca | По возможностям MCP |

Ключевые детали из [Bot connectors](https://orca.dev/docs/bots/connectors):

- Slack создаёт отдельное приложение на каждого бота и требует один **App Configuration Token** на рабочую область; админ может потребовать подтвердить приложение.
- GitHub и Linear: собственные ваши действия (комментарии, push) бота не будят; исключение — правило вида «ревьюй мои новые PR». Изменения со стороны GitHub (CI, конфликты, merges, alerts) будят включённое правило.
- Вебхук — универсальный мост для любого инструмента; URL равносилен паролю, для защиты есть signing secret и **Rotate key**.

### 2.1. GitLab и Redmine не входят в нативные коннекторы

На 2026-12-18:

- **GitLab connector** — открытый запрос [#46590](https://github.com/stablyai/orca/issues/46590). Там же описан проверенный вручную мост: GitLab project webhook → автоматизация `webhook.call` с подписью **Standard Webhooks**, фильтры по `body.object_kind`, `body.user.username`, ответ бота через `glab issue note` / `glab mr note`. Автор подтверждает сквозной прогон на Orca 1.4.267: ответ на комментарий появился через 22 с (issue) и 16 с (MR), подпись валидна, поддельный вызов получает 401, свой ответ без упоминания отфильтрован. Ограничения моста: запуск идёт как автоматизация, а не как разговор, `orca bot reply` в нём отказывает, «Who can ask» заменён фильтром по username, всё настраивается руками. Для self-managed нужны права администратора проекта, чтобы повесить hook.
- **События GitLab** — открытый PR [#46621](https://github.com/stablyai/orca/pull/46621) от того же автора: `gitlab.comment`, `gitlab.issue_opened`, `gitlab.mr_opened`, `gitlab.mr_merged`, `gitlab.pipeline_failed`, фильтры `in=`, `from=`, `contains=`, `host=`; Orca сама вешает подписанный webhook через `glab`. PR требует GitLab 19.0+ и роль Maintainer, в состоянии `OPEN`, значит в 1.4.314 его ещё нет.
- **Redmine** — нативного коннектора нет. Есть community-плагин [plozmun/orca-redmine](https://github.com/plozmun/orca-redmine) (панель в сайдбаре и Node-worker, который ходит в Redmine REST и вызывает `orca` CLI) и [serhiichuk/orca-redmine-proxy](https://github.com/serhiichuk/orca-redmine-proxy) (Jira-REST v2 прокси поверх Redmine). В рабочем проекте уже есть скилл `redmine-cli` и CLI `redmine`, которым пользуется бот.

## 3. Что строит сообщество

| Источник | Что построено | Приёмы, которые стоит знать |
| --- | --- | --- |
| [mariano-aguero/orca-bots](https://github.com/mariano-aguero/orca-bots) | 10 ботов для инженерной команды: `pr-reviewer`, `gardener`, `standup-notes`, `pr-shepherd`, `chief-of-staff`, `eng-lead`, `ops-watch`, `pr-backlog`, `researcher`, `disk-cleaner` | Один бот — одна работа; `SOUL.md` короткий, процедура в skill; read-only по умолчанию, расширение прав вручную. Общие инструменты: `gh-changed.sh` пропускает запуск, если вывод не изменился; `automation-gate.sh` пропускает запуск по load average и минимальному интервалу; `pr-classify` задаёт единое определение «PR готов»; `slot-gate` ограничивает число worker; `weakened-check` блокирует ослабленные тесты; `reviewers` задаёт ревьюеров по репозиториям. Расписания разнесены по минутам (например, 0, 5/20/35/50, 15/45, 30) |
| [ngoclinh93qt/orca-bot-factory](https://github.com/ngoclinh93qt/orca-bot-factory) | Конвейер из 9 ботов, который берёт GitHub issue, строит, проверяет, шипит и релизит без человека, кроме утверждения дизайна | Один планировщик (`tick.sh`) каждые 5 минут разбирает `stations.tsv`; lease на станцию; fallback модели при лимите (`claude-limited.sh`, `codex-limited.sh`); станции-скрипты без модели; недельный token-budget на станцию; run log; метки и доска; защита ветки; плагин Bot Metrics показывает стоимость по ботам и станциям. Правило: книги ведут скрипты, думают агенты |
| [aaitor/orca-bots](https://github.com/aaitor/orca-bots) | Agent Skill `orca-bot-builder`: из брифа делает `SOUL.md`, runbook и пиксельные аватары; пять примеров ботов (releaser, architect, marketer, admin, dealmaker) | Бриф: задания как запросы («release minor», «review PR #N»), где лежит истина, что бот может сам и что только черновиком, характер человека, а не список прилагательных. Guardrail в брифе: то, что публикует, отправляет, деплоит, платит или контактирует, ждёт владельца. Серьёзный тон для рискованных операций |
| [bpessagno.com/orca-bots](https://www.bpessagno.com/orca-bots) | Шаблоны `bot-designer` (задаёт до 5 вопросов и предлагает готового бота), `nightly-audit` (каждую ночь одна область: мёртвый код, неиспользуемые зависимости, flaky-тесты, TODO, lint-долг; один маленький cleanup PR, никогда не мержит), `done-check` (перепроверяет заявленный done-check, до 3 раундов, сверяет слова worker с diff и тестами), `pr-closer`, `change-watcher` | Цикл проверки отказа: сомнение — это провал; результат — evidence, а не пересказ отчёта; ротация областей аудита |
| [stone16/orca-bot-starter](https://github.com/stone16/orca-bot-starter) и [Stometa](https://stometa.dev/posts/orca-bot-framework-workflow) | Трёхслойная схема: один总控 (оркестратор) → 8 доменных ботов → короткоживущие worker; 70 автоматизаций; один утренний дайджест | Человек держит только два гейта: вход (делать ли) и выход (мержить/публиковать ли). Шесть модулей бота: `SOUL.md` (три абзаца:定位/干法/Never), память, Items (`Needs you` для решений, прогресс молча), автоматизации, skills в Git, маршрутизация моделей. Автор честно называет цену: человек становится узким местом, «success» инструмента не равен результату, обслуживание памяти и конфигов требует времени. Заявленные «18×» — это его личные GitHub contributions, не измерение качества |
| [TornadoDai/orca-bot-office](https://github.com/TornadoDai/orca-bot-office) | Плагин-«рынок» 24 шаблонов и общих наборов ботов | Боты делятся бандлами (schedules, skills, MCP, memory, settings) с авторедакцией секретов |

Вторичные источники, не нормативные: [Orca Bots cheatsheet (devhints)](https://devhints.io/orca-bots), [Using Orca Bot: blog bot guide (youdozi)](https://youdozi.github.io/en/posts/2026-11-23-orca-bot-guide/), [ZenoLab: 90 free bot templates](https://zenolab.app/orca-bots/), [Orca Bots — Setup & Orchestration (itlibra)](https://arte.itlibra.com/en/articles/orca-bots-and-orchestration-guide), [AgentSignal: Orca Bots use cases](https://agent-signal.ai/blog/orca-bots-use-cases).

### 3.1. Проверенные пределы и боли

- [Field report #49802](https://github.com/stablyai/orca/issues/49802): правила из `MEMORY.md` подаются как «заметки», а не инструкции, и на длинном чате игнорируются; worker, упёршись в лимит агента, просто останавливается, без переключения; GitHub-события без Orca Cloud не разбудить; worker застревает на сетевой ошибке; коннектор отваливается посреди сессии; бот'ы правила уводят от нативных параллельных сабагентов ради Orca worker.
- [Issue #54999](https://github.com/stablyai/orca/issues/54999): запись бота и worker в GitHub идёт под аккаунтом владельца без пометки «это бот»; текстовые правила не удержали worker от переписывания чужого issue и `Closes #…` чужих задач; два бота параллельно сделали почти одинаковый PR, потому что не видят claim друг друга; поддержан запрос на атрибуцию, enforced guardrails, cross-bot claims и перепроверку состояния PR перед dispatch.
- [Issue #46590, комментарий](https://github.com/stablyai/orca/issues/46590) от 2026-12-09: для self-managed GitLab в `trigger-options` нет `gitlab.*`, а «эмулировать событие опросом по расписанию» — не рекомендованный путь; остаётся webhook-мост, требующий прав на проект.

## 4. Практики, которые повторяются у всех

| Практика | Опора | Следствие для нас |
| --- | --- | --- |
| Один бот — одна работа, один короткий `SOUL.md` | orca-bots README, bot-factory, Stometa, bot-builder | Не складывать триаж Redmine, ревью MR и отчёты в один `SOUL.md`; разные работы — разные боты или автоматизации |
| Процедура в skill, а не в `SOUL.md` | layout у orca-bots, aaitor, Stometa | Менять процедуру без переписывания личности и без сброса чата |
| Состояние — в Items и памяти, а не в `SOUL.md` | orca-bots, Stometa, Quickstart | «Жду MR», «нужно решение» — это items (`Needs you`, `Waiting`), а не текст в soul |
| Сначала отчёт, потом запись | все шаблоны и все community-боты | По умолчанию read-only; запись в GitLab/Redmine/Git — только по явному «да» человека |
| Дешёвые расписания | `gh-changed.sh`, `automation-gate.sh`, `--precheck`, `--disabled`, ручной запуск | Сначала precheck на отсутствие изменений и отключённый запуск, потом включение |
| Тяжёлая работа — worker в worktree | Orca docs, bot-factory, Stometa | Бот-координатор не правит код; worker и QA — отдельные сессии; независимая перепроверка результата |
| Не доверять текстовым правилам | Orca security (`enforced` vs `is told`), #49802, #54999 | Опасные действия ограничивать `Ask for approval`, `Who can ask`, read-only инструментами и ручным гейтом; исходящие действия человека-владельца считать видимыми ему и проверяемыми |
| Модель и контекст — под задачу | Stometa, `--extra-agent-args`, bot-factory fallback | Лёгкая проверка дешёвой моделью и чистой сессией; тяжёлое суждение — сильной; писать в `SOUL.md` лимит контекста и правило handoff |
| Машина должна быть доступна | Orca docs, #49802 | Боты на `work_windows` работают, пока Windows-хост бодрствует и Orca запущена; Windows-чаты не переживают перезапуск приложения |

## 5. Что уже настроено у вас (локальная проверка, read-only)

Проверки выполнены 2026-12-18 через `/Applications/Orca.app/Contents/Resources/bin/orca`; команды только читали состояние.

| Что | Значение |
| --- | --- |
| Версия Orca | `1.4.314`, локальный runtime `ready` |
| Парный хост | `work_windows` — удалённый Orca runtime по адресу `ws://100.81.8.18:6768` |
| Боты | Оба на `work_windows`, агент `pi`, не на паузе, `Linked: nothing`: **Bug investigation** (52 чата) и **Dependency updates** (1 чат) |
| Автоматизации на `work_windows` | 5, все включены: `Redmine баги на владельце` (`rrule 0 21 * * *`, Europe/Moscow), `Dependency updates: New advisories and major versions` (`rrule 0 9 * * 1`, Europe/Moscow) и 3 одноразовых (`once.by`): напоминание по #19867, ожидание MR !984/!985 по #20050, ожидание MR RA !391–!394 по #20046/#20047. Ни у одной нет `precheck` |
| Локальные автоматизации | Локально список пуст |
| Репозитории локально | `aeca-meta-front`, `aeca-va-front`, `aeca-ca-front`, `aeca-ra-front`, `Expec`, `hermes-meta-tools`, `spec-tools-meta` |
| Репозитории на `work_windows` | `C:\Users\ELaskutkin\work\aeca-meta-front` и клоны в `repos/` |
| Как боты работают с GitLab и Redmine | Через CLI на `work_windows`: `glab api` для MR и пайплайнов, `redmine` (профиль `aladdin-ext`) для тикетов; из промптов автоматизаций видно использование `node -e` для разбора JSON и `orca orchestration send` для передачи правок worker |

### 5.1. Что уже покрыто ботами

- **Ночной разбор багов Redmine** (`Bug investigation`, ежедневно 21:00 MSK): берёт открытые ошибки на владельце, разбирает причины, готовит сводку и вопросы в items; правок не делает.
- **Ожидание MR и закрытие цикла** (одноразовые автоматизации): проверяют state MR через `glab api`, при merged закрывают тикет Redmine и item; при открытом MR ставят следующий срок; при красном пайплайне/конфликте отправляют правку worker.
- **Проверка зависимостей** (`Dependency updates`, понедельник 9:00 MSK): read-only отчёт по трём npm-проектам на `origin/develop` (уязвимости, мажорные версии), без установки пакетов и MR.

### 5.2. Что видно в рабочем проекте как опора для новых автоматизаций

`aeca-meta-front` — метарепозиторий трёх продуктов PKI (CA, RA, VA) с жёсткими правилами: `aeca-meta-front/AGENTS.md` запрещает ИИ-артефакты в продуктах, оркестратор не правит продуктовый код, одна задача — один worktree — один писатель, коммит после независимой проверки, push отдельным решением; см. также `aeca-meta-front/docs/agents/contour.md` и `aeca-meta-front/docs/agents/worktrees.md`.

| Ресурс проекта | Что даёт для автоматизации |
| --- | --- |
| `mise run check` | Тесты ast-grep, `ast-grep scan` по клонам, проверка отсутствия ИИ-артефактов |
| `mise run lint` | `rumdl`, `typos`, `agnix` по текстам и настройкам агента |
| `mise run status` | Ветка и число изменённых файлов в каждом клоне |
| `mise run zero-files <путь>` | Проверка конкретного рабочего дерева Orca |
| `mise run graphs` | Сборка графов Graphify по клонам и общий граф с `provenance.json` |
| `mise run kit-diff` | Расхождение `aeca-common` между тремя клонами |
| `openspec/` | Store `aeca` с активными изменениями: `ca-3-0-json-connections`, `ca-connection-point-kerberos`, `ca-export-password-validation`, `redmine-20012`, `redmine-20086-license-version-control`, `unify-datatable-architecture`; у `ca-connection-point-kerberos` и `redmine-20086-license-version-control` есть незакрытые задачи, у остальных на момент проверки открытых пунктов нет |
| `scripts` в продуктах | `i18n:check`, `i18n:status`, `i18n:lint` в CA и VA; `lint`, `test`, `test:storybook`, `steiger`, `sbom` в CA/RA/VA |
| GitLab CI метарепозитория | Один джоб `check`: `mise install --locked` и `hk check --all` |
| Redmine и GitLab | Трекер и MR-процесс продуктов; скилл `redmine-cli` и CLI `glab` уже используются на `work_windows` |

## 6. Что ещё можно автоматизировать в рабочем проекте

Ниже — кандидаты, отсортированные по соотношению «польза / риск». Все новые автоматизации стоит создавать read-only и с `--disabled`, затем включать после ручного прогона (`orca automations run`). «Гейт» — действие, которое без явного «да» человека не выполняется.

| # | Автоматизация | Триггер и precheck | Что делает | Гейт |
| --- | --- | --- | --- | --- |
| 0 | Улучшить существующие | Для двух регулярных добавить precheck, который сравнивает список тикетов/`package-lock`/HEAD с прошлым снимком и молча пропускает запуск без изменений; одноразовые ожидания MR свести к одному item-списку или оставить как есть, но следить, чтобы не появлялись дубликаты | Экономия токенов и внимания; меньше шумных запусков | — |
| 1 | GitLab MR дайджест | Ежедневно утром по будням; precheck сравнивает `updated_at`/sha MR-очереди | Открытые MR, где запрошено ревью у владельца, красный pipeline, конфликт, нет ревьюера; ссылки и краткий разбор | Без комментариев в GitLab; фикс — отдельным worker после «да» |
| 2 | Разбор падений GitLab CI | Расписание (или webhook-мост после проверки) + precheck на новые упавшие pipeline | Классификация flaky/настоящее, причина, первый упавший тест; для настоящего — черновик тикета/фикса | Сначала отчёт; worker и правка только после согласия |
| 3 | Чистота OpenSpec | По понедельникам; precheck по изменению `openspec/` | `openspec validate --strict --store aeca`, список активных change с числом незакрытых задач, устаревшие change, старые `report.md`/Retro | Отчёт; правки в метарепозитории — черновик после согласия |
| 4 | Здоровье репозитория | По понедельникам; precheck по HEAD клонов | `mise run status`, `mise run check`, `mise run lint`; сводка по продуктам и правилам ast-grep, отдельно — расхождение правил и кода | Отчёт; правило/тест ast-grep — черновик после согласия |
| 5 | Расхождение `aeca-common` | По понедельникам или при изменении клонов | `mise run kit-diff`: какие файлы есть только в одном продукте, кто впереди; список кандидатов на синхронизацию | Отчёт; переносы — отдельной задачей |
| 6 | Дрейф документации | По средам | Сверка `DESIGN.md`, `CODING_STANDARDS.md`, `AGENTS.md`, `docs/products/*` с кодом: устаревшие пути, токены, примеры, раздел «Долг по расхождениям» | Отчёт; правка документации после согласия |
| 7 | i18n-дрейф | По понедельникам | `i18n:status`/`i18n:check` в CA и VA: недостающие/лишние ключи, неиспользуемые строки | Отчёт; фикс после согласия |
| 8 | Security-сводка | По понедельникам | Секреты и private key в свежих MR-диффах (через `glab api`), уязвимости из `npm audit`/advisories, небезопасные дефолты; для находок — приватный вопрос в чат | Ничего не публиковать; отчёт только владельцу |
| 9 | Утренний дайджест | Ежедневно | Один короткий отчёт: items со статусом `Needs you`, влитые/висящие MR, баги Redmine, активные change, результаты остальных ботов | Только чтение |
| 10 | Гигиена worktree | По пятницам | Список деревьев в `.worktrees/` (через `orca worktree list`), незакоммиченные изменения, ветки после merge | Удаление — только `orca worktree rm` после явного подтверждения; `rm -rf` запрещён правилами проекта |
| 11 | Обновление графов | При изменении HEAD продуктов | `mise run graphs` обновляет `graphs/` и `provenance.json`; precheck — сравнение HEAD | Тяжёлая операция; запускать только при изменении, не чаще раза в неделю |
| 12 | Проверка результата worker | По событию/по запросу | Аналог `done-check`: перепроверить заявление worker по diff и тестам, вернуть расхождение | Не правит код сам; максимум N раундов, затем эскалация |

### 6.1. Чего не автоматизировать без дополнительных гарантий

- **Merge, push, approve, request changes** в GitLab — правила Orca считаются текстовыми, а запись идёт от аккаунта владельца без пометки бота ([#54999](https://github.com/stablyai/orca/issues/54999)); в проекте коммит и push уже требуют отдельного решения человека.
- **Закрытие тикетов Redmine и правка чужих issue** — только по подтверждённому evidence (merged MR, результаты тестов) и после явного «да»; уже существующие one-shot по MR — пример такого подхода.
- **Автоматическое исправление бага без воспроизведённой причины** — по методологии проекта неясный случай остаётся диагностикой, а не догадкой.
- **Прямая правка продуктового кода из метарепозитория** — запрещена правилом 2 `AGENTS.md`; изменять может только worker в worktree продукта.
- **Регулярный опрос GitLab вместо события** — при появлении нативного `gitlab.*` в Orca нужно проверить сборку; до этого webhook-мост из #46590 предпочтительнее частого polling, но требует GitLab 19.0+ и прав Maintainer.

### 6.2. Рекомендуемый пилот

1. **Добавить precheck и отключить лишние запуски** у двух регулярных автоматизаций и проверить ручным `orca automations run`, что отчёт формируется и пустой запуск пропускается.
2. **Один новый бот «AECA weekly health»** с тремя read-only работами: OpenSpec-гигиена, здоровье репозитория (`mise run check`/`lint`/`status`), расхождение `aeca-common`. Сначала `--disabled`, потом один ручной прогон, потом включение расписания. По практикам сообщества — отдельные автоматизации на каждую работу с precheck, а не один длинный промпт.
3. **GitLab MR/CI-наблюдение** — сделать read-only расписание с `glab api` и precheck; параллельно проверить webhook-мост из #46590 на одном проекте (нужны права Maintainer и GitLab 19.0+), и переходить на нативный `gitlab.*`, когда PR #46621 попадёт в релиз.
4. **Security-сводка и дрейф документации** — после стабилизации первых трёх, чтобы не плодить шумные отчёты.

## 7. Границы проверки

- Публичные источники прочитаны 2026-12-18. Версия Orca локально — `1.4.314`; состояние ботов и автоматизаций на `work_windows` получено read-only командами `orca bot list`, `orca bot chats`, `orca automations list`, `orca repo list`, `orca status`. Ни одна автоматизация, бот и настройка не изменялись.
- PR #46621 (события GitLab) на момент проверки в состоянии `OPEN`; issue #46590 тоже открыт. Считать `gitlab.*` доступным в 1.4.314 оснований нет.
- Утверждения блогов (включая «18×» у Stometa) — авторские наблюдения, в этом исследовании не проверялись. Вторичные источники приведены как примеры практик, не как нормативные требования.
- Рабочий проект `aeca-meta-front` прочитан без изменений; активные change и число задач в них могут измениться после этой проверки.
- Локальные боты на `work_windows` работают через `pi`-агента; фоновые `Look around` и `Memory upkeep` в документации описаны для ботов на Claude Code и Codex, поэтому для ваших ботов их поведение не подтверждено.
- Русские пометки «на 2026-12-18» и локальные пути — снимок состояния, а не постоянный договор.

## Источники

### Документация Orca

- [Bots quickstart](https://orca.dev/docs/bots)
- [Bot use cases](https://orca.dev/docs/bots/use-cases)
- [Bot connectors](https://orca.dev/docs/bots/connectors)
- [Bot security](https://orca.dev/docs/bots/security)
- [Scheduled automations](https://orca.dev/docs/cli/automations)
- [Import a bot](https://orca.dev/docs/bots/import)

### Community

- [mariano-aguero/orca-bots](https://github.com/mariano-aguero/orca-bots)
- [ngoclinh93qt/orca-bot-factory](https://github.com/ngoclinh93qt/orca-bot-factory)
- [aaitor/orca-bots](https://github.com/aaitor/orca-bots)
- [Orca bot templates — Bautista Pessagno](https://www.bpessagno.com/orca-bots)
- [TornadoDai/orca-bot-office](https://github.com/TornadoDai/orca-bot-office)
- [stone16/orca-bot-starter](https://github.com/stone16/orca-bot-starter)
- [Stometa: как я использовал Orca Bot](https://stometa.dev/posts/orca-bot-framework-workflow)
- [plozmun/orca-redmine](https://github.com/plozmun/orca-redmine)
- [serhiichuk/orca-redmine-proxy](https://github.com/serhiichuk/orca-redmine-proxy)

### Обсуждения Orca

- [Issue #49802 — field report](https://github.com/stablyai/orca/issues/49802)
- [Issue #54999 — запись от имени владельца, guardrails, claims](https://github.com/stablyai/orca/issues/54999)
- [Issue #46590 — GitLab connector и webhook-мост](https://github.com/stablyai/orca/issues/46590)
- [PR #46621 — события GitLab в автоматизациях](https://github.com/stablyai/orca/pull/46621)

### Вторичные источники

- [Orca Bots cheatsheet (devhints)](https://devhints.io/orca-bots)
- [Using Orca Bot: blog bot guide (youdozi)](https://youdozi.github.io/en/posts/2026-11-23-orca-bot-guide/)
- [ZenoLab: 90 free Orca bot templates](https://zenolab.app/orca-bots/)
- [Orca Bots: Setup, Slack Integration, and Orchestration](https://arte.itlibra.com/en/articles/orca-bots-and-orchestration-guide)
- [Orca Bots: use cases (AgentSignal)](https://agent-signal.ai/blog/orca-bots-use-cases)

### Локальные файлы рабочего проекта

- `aeca-meta-front/AGENTS.md`, `README.md`
- `aeca-meta-front/docs/agents/contour.md`, `docs/agents/worktrees.md`, `docs/agents/tooling.md`
- `aeca-meta-front/mise-tasks/` (`check`, `lint`, `status`, `zero-files`, `graphs`, `kit-diff`)
- `aeca-meta-front/openspec/`
- `aeca-meta-front/.agents/skills/redmine-cli/SKILL.md`
