# OpenSpec: практики использования и улучшения

Снимок: декабрь 2026. Основа — официальные docs Fission-AI/OpenSpec и
расшифровки субтитров YouTube-роликов (получены `yt-dlp`, список в конце).
У четырёх роликов субтитры не скачались (HTTP 429) — они учтены по описанию и
названию. Авторы идей в скобках; ссылки на ролики — в разделе «Источники».

## Карта роликов

| Ролик | Канал, дата | Что внутри |
| --- | --- | --- |
| [Beginner's Guide to SDD With OpenSpec](https://www.youtube.com/watch?v=9MImID9o8MQ) | Philipp Lackner, 2026-10-07 | 43-минутный курс: init, propose/apply/archive (по описанию) |
| [Spec-Kit vs. OpenSpec vs. your own framework](https://www.youtube.com/watch?v=Ln64NESfgzg) | Philipp Lackner, 2026-11-22 | сравнение трёх подходов (по описанию) |
| [OpenSpec on a Real Project: What the Demos Don't Show](https://www.youtube.com/watch?v=YHPMs252Opc) | Dmitrii Balakin, 2026-07-18 | 2 месяца на реальном приложении (E2E-шифрование, offline, sync, PWA): что работало, что усложнилось (по описанию) |
| [OpenSpec: от промптов по капле — к процессу](https://www.youtube.com/watch?v=IlGBXElis8c) | Cola Kamornik, 2026-11-06 | 9 месяцев OpenSpec у команды: что дописали, чтобы заработало |
| [Гайд по Spec Driven Development на практике](https://www.youtube.com/watch?v=QY-TcUTci4g) | ВебКадеми / Ю. Ключевский, 2026-09-10 | когда SDD нужен и какие слои документации держать |
| [OpenSpec + BDD + TDD + Claude Code Rules](https://www.youtube.com/watch?v=tSpj7muShX0) | Rolling Scopes School, 2026-06-16 | практический доклад: проблемы и что пришлось дописать |
| [Мультиагентный SDD на OpenSpec](https://www.youtube.com/watch?v=nntQKlHS-z4) | Гриненко про / Кир Белевич (Яндекс), 2026-10-01 | оркестратор + субагенты, гейты после артефактов |
| [Podlodka #486: SDD на практике](https://www.youtube.com/watch?v=JU13uM2b7WM) | Podlodka, 2026-07-20 | спор о длине спек и месте SDD рядом с BMAD/вайб-кодингом |
| [SDD with OpenCode and OpenSpec](https://www.youtube.com/watch?v=M3dp9u1wZes) | Intent Driven Development, 2026-05-10 | рабочий сетап: профиль команд, схемы, скиллы, коммиты |
| [OpenSpec Changes Everything (Full Tutorial)](https://www.youtube.com/watch?v=5oUmpdpbejk) | Nathan Sebhastian, 2025-11-18 | базовый туториал, сравнение со Spec-Kit |
| [How I Do SDD With Claude Code + OpenSpec](https://www.youtube.com/watch?v=6RVG04Zzmss) | Nathan Sebhastian, 2026-12-08 | разбор своего процесса (по описанию) |
| [OpenSpec: NEW Toolkit Ends Vibe Coding](https://www.youtube.com/watch?v=gHkdrO6IExM) | WorldofAI, 2025-10-12 | туториал, 260k просмотров |
| [OpenSpec GitHub Tutorial: SDD for AI Coding Assistants](https://www.youtube.com/watch?v=mNlXDfAa22k) | Alex Hitt, 2026-07-02 | пошаговый туториал |
| [Plan, Validate, and Archive AI-Assisted Code Changes](https://www.youtube.com/watch?v=aIVP6vIKU3U) | Alex Hitt, 2026-11-30 | plan → validate → archive |
| [OpenSpec Changed How I Vibe Code](https://www.youtube.com/watch?v=rmUvoprZpWk) | Action QA, 2026-03-28 | живой прогон с нуля, explore перед propose |
| [OpenSpec: a spec layer that fits real codebases](https://www.youtube.com/watch?v=Qru7ewQPC38) | The Sensible Programmer, 2026-07-27 | критичный разбор с числами bake-off |
| [An introduction to OpenSpec](https://www.youtube.com/watch?v=N-MftbmnmMo) | OpenSpec (офиц.), 2026-03-06 | позиционирование за 2 минуты |
| [OpenSpec is Insane](https://www.youtube.com/watch?v=wZFOW89Lsc0) | AI Stack Engineer, 2026-03-02 | обзор туториала |

## Планирование и размер change

- **Explore до propose.** Официальные docs называют это привычкой №1 («когда не
  уверен — explore before propose»). На практике повторяют Action QA и Hari
  Krishna: сначала разговор и чтение кода, потом change.
- **Дробить артефакты вручную.** Hari Krishna (Intent Driven Dev) выбирает
  `opsx new` + `continue` по одному артефакту вместо one-shot `propose`:
  на каждом шаге свежий контекст, можно остановиться или поправить прошлое.
  `ff` (fast forward) — когда весь scope уже понятен (official docs).
- **Один change — одна мысль.** Официальный checklist: если описание требует
  нескольких «и ещё», это два change. Bake-off (Lapp) называет практический
  потолок — около 10 задач на change.
- **Коммитить по ходу.** Hari коммитит после каждого артефакта (proposal,
  design, specs, adr, tasks) и обязательно перед worktree/параллельной
  работой; `openspec/` целиком лежит в git (официальный team-workflow).
- **Заполнять `context:` в `config.yaml`** (официальный совет; повторяет
  Sensible Programmer): стек, архитектура, конвенции — иначе proposal выходит
  шаблонным.
- **Спека — поведение, не код.** Один `SHALL`/`MUST` на requirement,
  проверяемые сценарии, включая пустой ввод, ошибки и повторный клик; дельты
  `ADDED`/`MODIFIED`/`REMOVED`; никаких путей и классов в спеках
  (docs `writing-specs`, `reviewing-changes`).
- **Читать план до apply.** Сначала proposal (тот ли проблему решаем), затем
  дельты («правильно ли определено done»), потом tasks. Самая ценная находка —
  то, о чём вы забыли сказать (docs `reviewing-changes`).

## Как сообщество усиливает OpenSpec

### Роли, скиллы и независимая проверка

- **Один агент на всё не находит баги.** Николай (Cola Kamornik): первые
  недели один агент писал и сам себя проверял — находил примерно ноль багов.
  Добавили роли-скиллы: proposal — продукт (+ дизайнер), apply — разработчик,
  verify — четверо проверяющих: сверка со спекой, code review, security, QA.
  У каждого свежий контекст; красный результат дальше не пускает.
- **Роли собирают из чужих библиотек.** 70% — лучшие идеи из трёх публичных
  наборов по роли, 30% — проектные правила (самое ценное). Перенос между
  проектами: копировать и переписывать только проектную часть, не «копируй как
  есть». Роль — не промпт, а файл: миссия, обязательное чтение, гейты с
  вердиктом, право сказать «не делать».
- **Проверять роли на знакомых багах.** Прогнать новую роль/правило на старом
  change с известным багом (поймала — оставить); прогонять старую и новую
  версию на одной задаче; диф роли ревьюить как код.
- **Тестировать тесты.** Rolling Scopes (Сергей): на большой задаче агент
  соскакивает с TDD (код пишет, тесты «потом»). Поэтому контролировать не
  только код тестами, но и качество тестов — мутационным тестированием; дробить
  задачи и запускать одного субагента на задачу.
- **Архитектурные правила как спеки.** Кир Белевич держит архитектурные
  ограничения (направление импортов, запреты слоёв) в спеках и проверяет
  линтером; маппинг «requirement/сценарий → тест с тем же именем»; если тест
  написать нельзя — `it.skip`-заглушка с решением.
- **ADR вне change.** Hari выносит долговечные ADR в отдельную папку, чтобы
  архив не уносил их; design и следующие change читают действующие ADR.

### Знания и фидбек-луп

- **База знаний с индексом.** `AGENTS.md` → индекс → один файл по маршруту;
  агент не читает всё подряд (иначе токены и шум). Документацию пишем только
  после прошедших проверок, а не «под баг».
- **Фидбек-луп на архивации.** Каждый change перед archive проходит чек-лист:
  что изменить в docs/ARCHITECTURE/ролях/глоссарии или явно «неприменимо».
  Промах агента — повод дописать правило в роль. Это держится замком, а не
  дисциплиной (см. ниже).
- **Скиллы на шаги через `config.yaml`.** Hari привязывает к артефактам
  grill-me на proposal, C4-диаграммы на design, Gherkin-авторинг на specs;
  Gherkin-спеки потом извлекаются в `.feature` и становятся e2e-тестами
  (Playwright).

### Хуки и гейты

- **Замок перед archive.** У Николая хук перед shell-командой ловит
  `openspec archive` (и `mv` папки change) и запускает скрипт: все проверки
  `PASS` с датой и вердиктом, нет открытых чекбоксов задач, документация
  обновлена или «неприменимо». Иначе — блок с конкретной причиной, агент идёт
  чинить.
- **Свежесть проверок.** Проверка ниже по цепочке не может быть старше
  изменения кода выше: поправили код после ревью — ревью и проверку заново.
- **Пропуск только с причиной.** Запись в репозитории с явным skip-решением;
  есть режим для CI (потерянные вставки — красный).
- **Границы замка.** Защищает от забывчивости, а не от умысла: смотрит текст
  команды, время проверок, но не сам diff; от подделки — человеческое ревью и
  CI.
- **Вставки отдельно от OpenSpec.** `openspec update` перезаписывает команды
  вместе с вашими вставками (про гейт и фидбек-луп) — держать их отдельно и
  возвращать скриптом.

### Мультиагентность и гигиена контекста

- **Оркестратор + роли.** Кир Белевич: оркестратор только маршрутизирует,
  планировщик/реализатор/ревьюер — субагенты; пользователь общается только с
  оркестратором. Гейт после proposal (частая боль: «я не согласен, а он уже
  убежал дальше»).
- **Последовательные субагенты.** Rolling Scopes: не запускать нового
  субагента до конца предыдущего (параллельные тесты переполняют память и
  роняют машину); одна задача за раз; при блокере — стоп и вопрос человеку;
  разметка задач в `tasks.md` переживает обрыв.
- **Параллельные change — в worktree.** Hari: коммит → worktree на change →
  субагент → проверка → merge; свой «bulk apply» поверх OpenSpec.
- **Свежий контекст и область.** Очистка сессии между артефактами; модульные
  `CLAUDE.md`/`AGENTS.md` и субагенты под роль сокращают cold start (у Сергея:
  50k → 30k токенов); следующий шаг — роли с ограниченным набором скиллов.
- **Коммиты — на человеке, пока агент не заслужит.** Сергей: агент может
  испортить код и сам решить, что «сборка прошла» — коммиты вручную.

## Ограничения и цифры

The Sensible Programmer разбирает bake-off Джона Лаппа (июнь 2026): один PRD,
7 фаз, два прогона — Claude Code против Claude Code + OpenSpec.

- **Плюсы:** вопросов в 2,5 раза больше (40 против 16), тем для обсуждения в
  2,6 раза больше, в 2 раза больше критических проблем; на трёх однозначно
  решённых пробелах в требованиях OpenSpec совпал 3/3, обычный Claude — 0/3;
  план менялся меньше (3,6% против 11,4%).
- **Минусы:** 5,5 ч против 2,4 ч и $190 против $60; кода в 1,6 раза больше
  (и около 1,5x цикломатика), 96 тестовых файлов против 46 (~900 против ~484
  тестов); из четырёх подложенных дефектов в PRD (два противоречия, два
  пробела) не поднят ни один (обычный Claude — один); потолок ~10 задач;
  кросс-доменная слепота (агент дублирует хелперы, потому что не видит соседние
  спеки); `SHALL` в спеках порождает неиспользуемый код.
- **Когда не надо:** однострочные правки и мелкие баги; когда дизайн уже ясен;
  когда упёрлись в цену токенов; очень большой единый change.
- **Советы из того же разбора:** начать с одного реального небольшого change;
  explore перед propose; заполнить `context:` в `config.yaml`; коммитить
  `openspec/`; реально читать сгенерированные спеки.
- **Другие данные из ролика:** Kai Hendry (май 2026) — итерации медленнее, чем
  просто чат, расход токенов тревожит; апрельский разбор 2026 — редизайн
  фронтенда на Codex/GPT 5.3 (2 часа) дал почти исходный результат, Copilot +
  Haiku плавнее, но не лучше; в итоге удалили фреймворк и оставили один
  `instructions.md` (быстрее и дешевле).
- **Podlodka #486** (Алексей Верховский, BMAD): «должны ли спеки быть
  длинными»; спецификация — артефакт, передающий контекст в текущую сессию, а
  не священный документ; `spec as source of truth` пока скорее впереди
  технологий; улучшения проверять на своих недавних реальных изменениях,
  сравнивая «до/после».
- **Самокритика автора кейса на 9 месяцев:** «OpenSpec из коробки не взлетел»;
  первые недели — как «заставить бегать скелет»; без процесса скиллы и база
  знаний не спасают.

## Что из этого полезно f-stack

Уже совпадает: `explore` первым артефактом во всех схемах; план/ревью до apply;
жёсткие гейты (`/f-stack apply`, verify, review-вердикт, archive); артефакты-
вердикты `plan-review.md` и `code-review.md`; `finalize`/`retrospective`;
независимое ревью и лимит раундов; отдельный `deep` с `brainstorm`, `adr`,
`plan`.

Стоит добавить или проверить:

1. **Skip только с причиной.** Записывать в артефактах «проверка не
   применима: причина» — уже есть в шаблонах, но гейт не требует явного
   маркера.
2. **Свежесть.** Verify/review должны быть не старше последней правки
   (сейчас гейт смотрит только наличие; можно ловить по mtime/версии).
3. **Чек-лист документации на finalize.** «Что обновить: docs/ADR/глоссарий,
   или неприменимо» — в шаблоне есть, но archive не проверяет явный ответ.
4. **`context:` в OpenSpec `config.yaml`** — подсказка при установке и в
   `eff-plan`; без него proposal выходит шаблонным (совет docs и YouTube).
5. **Коммит-дисциплина по артефактам** — предложить в `deep`/`full`, но не
   автокоммитить (методология f-stack это и так требует).
6. **Проверять свои скиллы на старых багах и мутационное тестирование** —
   идеи для evals f-stack (сейчас evals офлайн, скиллы без проверки на
   известных дефектах).
7. **Четыре проверяющих у Николая** — наш `verify` шире; но идея
   запускать `security` и `spec-consistency` отдельными шагами в `deep`
   (сейчас один `plan-review`).

Не брать: цепочки из 16 артефактов, автозамену ролей/скиллов внутри change,
блокировку по времени без понимания diff, `openspec update` с вшитыми
командами — держать перезаписываемое снаружи.

## Источники

YouTube (все ссылки — в таблице выше; даты публикации по данным yt-dlp на
2026-12-18):

- [9MImID9o8MQ](https://www.youtube.com/watch?v=9MImID9o8MQ) ·
  [Ln64NESfgzg](https://www.youtube.com/watch?v=Ln64NESfgzg) ·
  [YHPMs252Opc](https://www.youtube.com/watch?v=YHPMs252Opc) ·
  [IlGBXElis8c](https://www.youtube.com/watch?v=IlGBXElis8c) ·
  [QY-TcUTci4g](https://www.youtube.com/watch?v=QY-TcUTci4g) ·
  [tSpj7muShX0](https://www.youtube.com/watch?v=tSpj7muShX0) ·
  [nntQKlHS-z4](https://www.youtube.com/watch?v=nntQKlHS-z4) ·
  [JU13uM2b7WM](https://www.youtube.com/watch?v=JU13uM2b7WM) ·
  [M3dp9u1wZes](https://www.youtube.com/watch?v=M3dp9u1wZes) ·
  [5oUmpdpbejk](https://www.youtube.com/watch?v=5oUmpdpbejk) ·
  [6RVG04Zzmss](https://www.youtube.com/watch?v=6RVG04Zzmss) ·
  [gHkdrO6IExM](https://www.youtube.com/watch?v=gHkdrO6IExM) ·
  [mNlXDfAa22k](https://www.youtube.com/watch?v=mNlXDfAa22k) ·
  [aIVP6vIKU3U](https://www.youtube.com/watch?v=aIVP6vIKU3U) ·
  [rmUvoprZpWk](https://www.youtube.com/watch?v=rmUvoprZpWk) ·
  [Qru7ewQPC38](https://www.youtube.com/watch?v=Qru7ewQPC38) ·
  [N-MftbmnmMo](https://www.youtube.com/watch?v=N-MftbmnmMo) ·
  [wZFOW89Lsc0](https://www.youtube.com/watch?v=wZFOW89Lsc0)

Официальная документация OpenSpec (репозиторий Fission-AI/OpenSpec, `main`):

- [docs/workflows.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/workflows.md)
  · [docs/writing-specs.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/writing-specs.md)
  · [docs/explore.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/explore.md)
  · [docs/reviewing-changes.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/reviewing-changes.md)
  · [docs/team-workflow.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/team-workflow.md)
  · [docs/customization.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/customization.md)
  · [openspec.dev/docs](https://openspec.dev/docs/concepts)
- [docs/schemas/schema.yaml](https://openspec.dev/docs/schemas/schema-yaml)

Вторичные упоминания (по пересказу в ролике Sensible Programmer, ссылка не
залинкована): bake-off Джона Лаппа (июнь 2026), сравнение Kai Hendry (май
2026), разбор фронтенд-редизайна (апрель 2026).
