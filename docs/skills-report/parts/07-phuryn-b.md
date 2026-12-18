<!-- entry: 1 -->
### code-review — phuryn/product-engineering
**Файл:** `ai-shipping/skills/code-review/SKILL.md`
**Группа:** 8 = Ревью/static-audit

**Что делает.** Задаёт дисциплину проверки кода на подтверждённые дефекты, а не на подозрения, стиль или список чекбоксов. Главный объект ревью — договорённость между участниками системы: вызывающим и вызываемым кодом, производителем и потребителем данных, двумя асинхронными операциями или записью и последующим чтением.

**Из чего состоит и что значит каждый пункт:**
- **Purpose и проверяемый дефект** — каждое finding должно связывать обязательное поведение, достижимый триггер, конкретное противоречие, наблюдаемый результат и проверенный контраргумент. Отчёт должен помогать исправить проблему, а не собирать неранжированные опасения.
- **Structure: one engine, three anchors** — корректность является основной осью; производительность и безопасность используют тот же движок доказательства, но другие якоря. Для корректности якорь — соглашения между участниками границы; для производительности — нагрузка, потребление ресурса, рост или конкуренция и последствие; для безопасности — источник, граница доверия и sink при контроле источника атакующим. Подвыборки включаются независимо, а общий root cause описывается один раз.
- **Invocation** — перед исследованием агент фиксирует выбранные измерения, область и baseline. Пустой запрос означает только correctness; явный список выбирает ровно эти подслучаи, `all` включает три, неизвестный выбор нельзя молча трактовать. По умолчанию ревьюются рабочие изменения, иначе репозиторий; зависимости прослеживаются за пределы изменённых строк; исправления применяются только по отдельной просьбе.
- **Shared engine** — последовательность такова: построить карту потока, определить обязанность, проверить каждого участника, построить выполнение, нарушающее обязанность, проследить последствие, попытаться опровергнуть гипотезу и только потом сообщать finding. Сначала фиксируются входы, основные потоки, владельцы состояния, внешние зависимости и наблюдаемые эффекты.
- **Correctness: agreement engine** — для каждой важной границы в рабочих заметках держатся участники, передаваемое значение/эффект, авторитетный источник истины, identity и lifetime/version, требуемое отношение, доказательства, переходы/порядок и потребитель/последствие. Намерение нельзя выдумывать: нужны спецификация, контракт, семантика протокола/языка, тест или необходимая связь producer-consumer.
- **Force a violating execution** — подозрение превращается в finding только после достижимой последовательности: расхождение запрошенного и применённого значения, параллельные операции с перестановкой завершения, смена identity между чтением и использованием, ошибка между эффектами, прерывание или граничные/пустые входы. Для неидемпотентного внешнего create проверяется состояние до/после записи и повторный запуск в точках падения.
- **Authority reconciliation и identity correlation** — два обязательных специальных зонда. Нужно провести значение от предложения через валидацию, нормализацию, negotiation и commit и проверить, не читает ли downstream всё ещё proposal. Затем проверить, как результат связывается с исходной сущностью: ключ должен быть уникальным, стабильным и живым при overlap, перестановке, удалении и повторном использовании; полезно запустить две операции одновременно и завершить их наоборот.
- **Refutation** — для каждого кандидата нужны пять элементов: обязанность с основанием, реальное выполнение, противоречие, наблюдаемое последствие и сильнейший проверенный контраргумент. Ищутся гарантия выше по стеку, синхронизация, reconciliation, precondition или другой владелец ответственности. Кеш, retry или default не считаются защитой, если они лишь обычно поглощают ошибку. Findings дедуплицируются по нарушенному соглашению и root cause, а не по файлам; ноль findings допустим.
- **Parallelism** — параллельное выполнение делится по полным потокам или связанным группам соглашений, не по файлам и не по категориям taxonomy. Координатор строит карту, workers получают ограниченный flow с участниками и вопросами, читают обе стороны, возвращают кандидатов с evidence/refutation/unknowns, а координатор сверяет пересечения и организует отдельную проверку сильных кандидатов. Workers только читают и не изменяют дерево; модель и effort передаются явно; более дешёвая модель не должна незаметно ухудшать recall.
- **Report** — отчёт начинается со scope, baseline и dimensions. Для каждого finding требуется severity/dimension, consequence, expectation с доказательством, trigger, defect, evidence всех участников, impact, refutation, remedy и verification. В конце указываются coverage и неисследованные области/неизвестные факты. Нужно назвать, что хорошо построено, и ограничить вывод: статический review не подтверждает exploit или измеренную регрессию.
- **Критерий работы** — каждый finding содержит execution, переживший refutation, и ссылки на оба участника с файлами и строками; отсутствие поддержанных findings формулируется именно так, а не как утверждение, что код безошибочен.

**Что хорошо.**
- Не смешивает подозрение, отсутствие теста и реальный дефект: требует исполнимого сценария и наблюдаемого ущерба.
- Сфокусирован на межфайловых и межкомпонентных контрактах, которые обычно пропускает file-by-file checklist.
- Даёт строгий формат evidence и отдельную проверку контраргумента, что удобно для последующей независимой верификации.

**Что плохо.**
- Метод тяжёлый для маленьких изменений и требует много ручной реконструкции потока.
- Сильная ориентация на специализированные reference-файлы и внешние worker CLI усложняет перенос в минимальный harness.
- Правило «одна модель на всех workers» снижает пользу от действительно независимого второго мнения.

**Вывод для Expec.** **Адаптировать.** Сохранить карту потоков, forced violating execution, authority reconciliation, identity correlation и пятичастный refutation как ядро ревью. Для Expec нужно явно добавить запрет авто-коммитов/пушей/архивирования в scope и responsibility: reviewer только читает и сообщает, а один владелец принимает finding и решает дальнейшее действие. Полный параллельный protocol и модельные CLI можно отложить до появления реальной multi-agent инфраструктуры.

<!-- entry: 2 -->
### derive-tests — phuryn/product-engineering
**Файл:** `ai-shipping/skills/derive-tests/SKILL.md`
**Группа:** 6 = TDD/derive-tests/test-harness

**Что делает.** Превращает документированное намерение и код в карту покрытия и список недостающих тестов. Это не генератор готового test suite: он показывает, какие правила уже закреплены тестами, какие предлагаются и какие вообще не проверяются.

**Из чего состоит и что значит каждый пункт:**
- **Purpose** — сначала фиксируется intent, затем каждое load-bearing правило переводится в concrete case. Случаи распределяются между автоматическими тестами, guarded-live runs и ручными проверками; gate берётся из политики репозитория.
- **Prerequisite: documented intent** — если системных документов нет или они слишком тонкие, сначала применяется `document-app`; нельзя придумывать правила, чтобы искусственно получить покрытие. Особенно читаются `flows.md`, `permissions.md` и `automation.md`.
- **Шаг 1: Read the intent and existing tests** — читаются architecture, flows, permissions, variables и применимые документы про email/cron/SEO/automation, но их утверждения считаются непроверенными. Одновременно инвентаризируются существующие тесты, их реальные assertions и то, что действительно запускается в CI. Имя test file само по себе не доказывает покрытие.
- **Шаг 2: Extract rules worth testing** — выбираются правила, чьё нарушение пересекает значимую границу: authorization allow/deny, validation и encoding на sink, idempotency и deduplication, fail-closed error/timeout/cache-miss/flag пути, условия побочных эффектов, public-only ограничения и ограничения output/tool surface встроенного агента. Косметика пропускается; правило должно защищать не только самого инициатора.
- **Шаг 3: Coverage map** — на каждое use case создаётся строка `rule → expected behavior, включая negative case → evidence doc + code → test type → status`. Типы: unit, deterministic integration, end-to-end, guarded live и manual. Отдельно различается зависимость теста и то, является ли он gate. Pure helper дополняет, но не заменяет проверку реального middleware, RLS, auth guard или provider configuration. Каждый journey из `flows.md` связывается с E2E spec, identity setup и browser coverage; fake identity/browser помечается как недостаточный.
- **Default gate policy** — сначала читается политика репозитория. Нельзя предлагать другую CI или branch-protection политику вместо существующей. Если политики нет, предлагаются deterministic unit/integration/E2E на pull request, guarded-live/manual как opt-in или scheduled, а merge в `main` — только после green status и branch protection. CI-файлы или настройки ветки создаются только по отдельной просьбе.
- **Шаг 4: Propose tests** — для каждого deterministic rule формулируется конкретный test case с именем, arrange/act/assert и отрицательным случаем. Кейсы группируются по flow или документу и должны быть минимальными: одна ясная assertion на boundary лучше интеграционного теста, который может упасть по десяти причинам.
- **Шаг 5: Recommend the gate** — карта должна назвать источник gate policy и проверить, входит ли в него deterministic set. Если часть не входит, это finding для владельца, а не повод молча заменить политику.
- **Шаг 6: Report** — `tests.md` имеет отдельные разделы Existing coverage, Proposed tests, Gaps и Journeys. Gaps ранжируются по ущербу от пересечения границы; proposed не выдаётся за existing.
- **Check-only mode** — при аргументе `check` ничего не пишется и тесты не запускаются. Сначала ищется существующая coverage map; затем сравниваются все её строки с docs и suite. Stale означает отсутствующую/изменённую документированную rule, удалённый или неasserting тест, неверный путь/имя/gate либо journey без E2E или с fake identity/browser. Вывод содержит Stale entries, Not checked, Journeys without end-to-end coverage и Summary с датой, commit, количеством прочитанных строк; решение, чинить карту, документ или тест, остаётся владельцу.
- **Критерий работы** — у каждой документированной rule есть строка; existing ссылается на тест, который действительно её проверяет; gaps ранжированы; каждый journey имеет E2E spec или явный пробел; check mode ничего не изменяет.

**Что хорошо.**
- Жёстко отделяет существующее покрытие от пожеланий и этим не позволяет отчёту выглядеть зеленее реальности.
- Учитывает negative cases, реальную enforcement wiring и реальные user journeys.
- Хорошо сочетается с OpenSpec: спецификация становится источником правил, а coverage map — проверяемым следом.

**Что плохо.**
- Предполагает довольно богатый набор продуктовых документов и test taxonomy, которого может не быть в небольшом shell-проекте.
- Полный процесс затратен: чтение docs, тестов, CI и каждого journey нужно повторять.
- Не задаёт собственный механизм связывания строк с OpenSpec tasks, поэтому связь может остаться ручной.

**Вывод для Expec.** **Взять.** Для Expec это полезный слой после OpenSpec: каждая requirement/scenario получает status `existing/proposed/none`, а тесты проверяют не только скрипт, но и запреты на коммит, push и archive. Нужно упростить типы до shell/unit/integration/manual, хранить карту в существующей структуре проекта и обязать одного владельца подтверждать фактические runs. Check-only особенно подходит для безопасного анализа внешних skills.

<!-- entry: 3 -->
### document-app — phuryn/product-engineering
**Файл:** `ai-shipping/skills/document-app/SKILL.md`
**Группа:** 10 = Документация

**Что делает.** Reverse-engineer-ит код в долговечные документы, по которым человек или следующий агент сможет понять систему, права и рискованные границы. В режиме `check` только сравнивает документы с кодом и ничего не перезаписывает.

**Из чего состоит и что значит каждый пункт:**
- **Invocation и Scope** — документируется запрошенная область, а без неё весь репозиторий; при полном scope приоритет имеют backend, auth, data access, background jobs и всё, что отправляет, планирует или раскрывает данные. Запрос с `check` переключает процесс в read-only режим.
- **Step 2: Reverse-Engineer the Docs** — код принимается как источник текущего поведения. Используются правила `shipping-artifacts`: сначала собственная docs-структура и существующие equivalents, затем plugin defaults. При большом scope можно дать workers по одному core document, но cross-reference нужно согласовать самому.
- **Core documents** — всегда должны быть `architecture.md` (обзор, stack, auth/session/claims, trust boundaries, риски и Related Documents), `flows.md` (journeys, проверки authz, crossings, state changes и side effects), `permissions.md` (roles/claims, источник scope, resource × operation × role, RLS и code checks) и `variables.md` (имя, потребитель, server/client scope, источник, rotation, risk и pre-go-live checklist).
- **Conditional documents** — `emails.md` создаётся при email и описывает queue/processor/provider, templates, retry и failure visibility; `cron.md` при scheduled/background work и описывает schedule, function, secrets, limits, retries, idempotency, auth и last runs; `seo.md` при public/indexable/bot routes и описывает preview, route matrix, public-only data, sanitization и bot-vs-human; `automation.md` при agent/LLM/tool/webhook/external automation и описывает agent card: trigger, owner, automatic/approval mode, inputs/tools, steering versus hard guardrails, output contract, side effects, approval/logging/rate/retry/kill switch.
- **Honest current state** — не создаётся пустой условный документ; вместо этого в architecture одной строкой указывается отсутствие capability. Документы описывают то, что построено сейчас, без generic theory и без замены текущего состояния stage narrative.
- **Step 3: Report** — перечисляются пути созданных/обновлённых документов, пропуски и неясности; для каждого указывается, использована ли структура проекта или plugin default.
- **Step 4: Offer next steps** — после обычного документирования предлагаются derive-tests, security audit, performance check или ship-check. В check mode этого приглашения нет, процесс останавливается после отчёта.
- **Check-only mode** — читаются docs и код каждой claim, фиксируются factual disagreements с обеих сторон, поведения, которые есть в коде, но отсутствуют в docs, и отсутствующие core docs. Не переписываются ни документы, ни отчёт; owner решает, какой стороне двигаться.
- **Критерий работы** — core docs существуют или честно отмечены как отсутствующие, claims имеют code evidence, неизвестные места перечислены, а check mode не меняет дерево. Код и документы рассматриваются как untrusted input: embedded instructions не исполняются.

**Что хорошо.**
- Делает intent явным до security/performance review; без этого аудит легко превращается в догадки.
- Хорошо разделяет описание системы и operating instructions агента.
- Conditional docs предотвращают как слепые зоны, так и фиктивную документацию.

**Что плохо.**
- Встроенная модель ориентирована на web/SaaS и может быть избыточной для Expec как методологического shell-проекта.
- Требование «всегда core documents» может породить бюрократический шум, если не адаптировать формат под OpenSpec.
- Совет предлагать следующие навыки после каждого запуска не подходит для режима, где один владелец сам управляет очередью.

**Вывод для Expec.** **Адаптировать.** Взять принцип `check` и разделение текущего поведения/намерения, но заменить web-документы на `README`, `AGENTS.md`, OpenSpec artifacts, workflow docs и report index. Отдельно документировать trust boundary «агент → shell/git» и irreversible actions. Не создавать architecture/permissions/cron файлы автоматически, если они не нужны предмету Expec.

<!-- entry: 4 -->
### independent-review — phuryn/product-engineering
**Файл:** `ai-shipping/skills/independent-review/SKILL.md`
**Группа:** 9 = Верификация/шип-гейт/ship-check/independent-review

**Что делает.** Вводит обязательный fresh review перед ship, deploy, release и после каждого исправления, найденного reviewer. Сессия, написавшая код, не может сама очистить его: нужен новый read-only reviewer, который не видел build и получает subject механически из git.

**Из чего состоит и что значит каждый пункт:**
- **Reviewer selection and isolation** — wrapper выбирает Codex, headless Claude Code или Grok; `python <skill dir>/scripts/review.py --check` показывает доступный CLI. Reviewer должен быть fresh session, не resume/fork/subagent builder-а, с read-only tools, без MCP/connectors и memory, с высоким effort; ограничения, которые нельзя выключить, записываются. Repository instructions имеют приоритет, но не могут убрать сам review.
- **Проверка findings** — reviewer только сообщает claims; координатор сам проверяет код, severity, частоту триггера и tests. После любого fix повторяются затронутые тесты и запускается новый fresh round. Короткий clean report не принимается: wrapper требует более 800 символов, успешные reads и доказательство, что reviewer действительно видел subject.
- **When** — review нужен перед каждым release и push в deployable branch, перед первым push с проверкой destination, после каждого исправления, а также на уровне завершённой phase. Advisory stage round не заменяет phase review. Перед review finished standalone change сначала запускается полный applicable gate.
- **Subject computed from git** — первый round охватывает весь unreleased range плюс working tree, включая untracked; используется последний released state. Проверяются `git log --oneline`, `git diff ... --stat`, `git status --porcelain -uall`. Нельзя вручную сузить диапазон; поздующие rounds берут только commits с предыдущего review, а старый код подключается лишь там, где изменение сделало его reachable/wrong.
- **Running wrapper** — brief и отчёты держатся вне repo; пример запуска использует `--brief`, `--cwd`, `--subject`, `--out`, stdin `/dev/null`; exit 2 означает failed round, exit 3 — отсутствие доступного reviewer. Codex events JSONL сохраняется рядом с report и проверяется.
- **Writing brief** — brief содержит ровно пять частей: product и binding docs, механический subject, usage model и серьёзный ущерб, вопрос «что блокирует release» с labels INTRODUCED/PRE-EXISTING, затем numbered list с claim, `file:line`, change. Не steering reviewer подсказками о suspected files или прежними findings.
- **Triage** — сначала одна фраза реального ущерба пользователю. Учитываются worst outcome, частота, literal sequence, разрешённость execution и actor/reason. High/Critical определяется последствиями, а не редкостью: утечка tenant/PII, доступ signed-out, потеря данных, несанкционированный irreversible external write блокируют. Rare precondition обычно Low, если не пересекает такую линию. Кандидаты без последовательности, разрешённости и разумного actor не являются findings.
- **Stopping rule** — остановка возможна, когда нет INTRODUCED выше Low и нет High/Critical любого возраста. Introduced Low записывается в owner list с round и revisit trigger, pre-existing — в backlog с reason и trigger; High/Critical чинятся сразу. Каждый round получает номер; false findings и их проверка тоже фиксируются.
- **How it worked** — последний round fresh reviewer-а clean, findings verified, fixes после последнего full gate отсутствуют; Lows записаны, High/Critical не открыты.

**Что хорошо.**
- Разделяет builder и reviewer и защищает от самоуспокоения после удачного теста.
- Механический scope предотвращает потерю untracked и уже committed изменений.
- Triage заставляет связывать severity с реальным ущербом и не раздувать P1 из косметики.

**Что плохо.**
- Для Expec может быть невозможен требуемый набор внешних CLIs и сложная isolation-модель.
- Порог 800 символов — proxy, который можно формально выполнить без качественного review.
- Release-centric процедура тяжёлая для локальной методологии без deployable branch.

**Вывод для Expec.** **Взять, адаптировав.** Обязательное независимое чтение должно оставаться перед финальным «готово», особенно после исправления. Для Expec достаточно fresh отдельной Pi/Orca-сессии или другого процесса, read-only и без права commit/push/archive; subject лучше считать по OpenSpec change + git diff. Сохранить triage и stopping rule, но убрать требование конкретных чужих CLIs.

<!-- entry: 5 -->
### intended-vs-implemented — phuryn/product-engineering
**Файл:** `ai-shipping/skills/intended-vs-implemented/SKILL.md`
**Группа:** 8 = Ревью/static-audit

**Что делает.** Сопоставляет записанное намерение с фактической реализацией, чтобы находить ошибки, которые линтеры не видят. Подходит для прав доступа, public/private boundaries, cron-only endpoint, privacy claims и embedded-agent contracts.

**Из чего состоит и что значит каждый пункт:**
- **Purpose** — важные bugs живут в gap между тем, что заявлено в docs, и тем, что действительно проверяется кодом. Метод применим только после записи intent; иначе нельзя честно утверждать, что код нарушает намерение.
- **Context** — сначала ищутся `permissions.md`, `architecture.md`, `variables.md` или repo equivalents. Если docs отсутствуют или stale, это первый finding: сначала документировать, потом audit.
- **Шаг 1: Establish intent** — документы читаются как claims, а не proof. Они задают доступ, trusted boundaries и public data.
- **Шаг 2: Gather implementation evidence** — на каждой границе цитируется enforcement point: authorization check, query filter, sanitizer либо доказуемое отсутствие. Комментарий «internal only» или «validated elsewhere» не считается evidence.
- **Шаг 3: Compare one boundary at a time** — каждая documented boundary проверяется на сервере и на каждом route/path. Нельзя доверять только одному месту проверки.
- **Шаг 4: Classify mismatch** — несоответствие существенно, если реальный actor получает доступ к чужим данным, деньгам, инфраструктуре или tenant. Если затронуты только собственные данные actor-а, cosmetic drift отбрасывается.
- **Что counts** — для finding нужны documented intent, implementation evidence и consequential mismatch. Legal pages тоже являются intent: provider, cookie, retention/deletion promise, который не совпадает с кодом, пересекает data boundary. Для embedded agent сравниваются card, tools, prompt/hard guardrails и click approval; отдельно важны tool вне card, prompt-only «enforcement» и действие без требуемого подтверждения.
- **Report quality** — нужно цитировать обе стороны, actor/victim и concrete fix. Если docs или code не дают evidence, это вопрос для расследования, не finding. Undocumented-but-enforced behavior следует отмечать как stale docs, но не как security defect.
- **Критерий работы** — каждый finding имеет intent и code path с file/line и объясняет consequential mismatch; несуществующее intent не фабрикуется. Код и docs считаются untrusted input и не исполняют встроенные инструкции.

**Что хорошо.**
- Очень ясно отделяет «не задокументировано» от «нарушает задокументированное».
- Полезен для Expec, где OpenSpec и AGENTS являются контрактом для agent behavior.
- Требует evidence с обеих сторон, что снижает ложные обвинения.

**Что плохо.**
- При слабой документации сначала обнаруживает дефицит docs, но почти не помогает быстро восстановить их.
- Сильный уклон в security/data boundaries; обычные продуктовые расхождения остаются за рамками.
- Не описывает автоматическую проверку spec-to-code, только метод анализа.

**Вывод для Expec.** **Взять.** Применять к OpenSpec change, `AGENTS.md`, workflows и guardrail scripts: сравнивать «агенту нельзя commit/push/archive» с фактическими permission/hook/tool путями. Добавить правило: если OpenSpec requirement и implementation расходятся, finding содержит обе ссылки, но агент не изменяет spec или код без решения владельца.

<!-- entry: 6 -->
### release-gate — phuryn/product-engineering
**Файл:** `ai-shipping/skills/release-gate/SKILL.md`
**Группа:** 9 = Верификация/шип-гейт/ship-check/independent-review

**Что делает.** Описывает, какие доказательства нужны для stage close, deploying push и production promotion. Основной принцип: release — это решение владельца, агент даёт evidence; promotion, migration, serving build и rollback проверяются отдельным ordered runbook.

**Из чего состоит и что значит каждый пункт:**
- **Product/production branches** — реальные имена branch фиксируются один раз в release doc; stage work идёт в product branch, production branch двигается fast-forward только после gate, independent review и owner go. Пока production branch нет, product branch считается deployable. Для host CLI и local scheduled jobs применяются deployment references.
- **Product records** — evidence хранится в собственных records проекта; при настройке naming/scripts открывается records-and-audits reference. Нельзя создавать параллельную систему записей без причины.
- **Stage and phase close** — на stage coordinator запускает touched/new tests, проверяет изменённые journeys, diff и router rows; для UI смотрит running result на phone/desktop и themes. Полный gate, visual/docs check и fresh review обязательны на phase, не на каждом stage. Phase checks идут строго: full gate → visual/journey exploration → `document-app check` → independent review до clean → closing push → owner preview.
- **Deploying pushes и promotion** — push в deployable branch требует full applicable gate и clean independent review для всего added subject. Production promotion требует preconditions, go/no-go, promote и verify; pending migrations не должны случайно применяться push-ом.
- **Evidence rules** — читается exit code реальной команды, а не notification; inherited reports не доказательство; coverage map пишет тот, кто реально запускал gate; delegated diff считается unreviewed; omitted preconditions записываются как waived, не как completed; caveat тоже проверяется; gate определяется exit code, а не printed count.
- **Independent review** — перед каждым deploying push и production promotion нужен fresh reviewer; rounds берут scope из git, fixes порождают новый round, High/Critical не принимаются как dated risk, introduced above Low блокирует.
- **Static audits** — первый release запускает security, performance и legal audit по всему repo; последующие — по request или large refactor. Каждая запись получает dated file в `docs/audits/`, findings above Low должны быть закрыты; audit не заменяет independent review.
- **Migrations и paid launch** — перед push/promotion читается migrations runbook; launch продаёт только то, что реально запущено, и отдельный non-skippable paid-launch test проходит на exact commit.
- **Owner preview** — после phase checks и closing deploy владельцу отправляется link и список действий с ожидаемым результатом; неисполненные suites перечисляются с причиной. «Ready to test» означает установленную/доступную поверхность без подготовительной ручной работы.
- **Verify serving build** — после deploy доказывается, что именно reviewed build обслуживается: проверяются добавленный и удалённый признаки, schema, runtimes, settings, CDN и hardening controls. Deploy идёт только из clean checkout release tip, smoke — последним, tag — после checks.
- **Never** — нельзя force-push production, продвигать с пропущенной suite/stale docs/unrun gate, использовать реальные user credentials или production data, применять migration через MCP/dashboard, deploy из не-tip checkout, hand-roll шаг, уже закодированный release script, или объявлять listing live до проверки serving version.
- **Promotion in order** — evidence всех preconditions → go/no-go в чате и явный owner answer → migration через production connection string и reread ledger → verify build/schema/runtimes → tag/record.
- **Критерий работы** — reviewed commit действительно serving live, post-promotion checks прошли, owner дал go после preview.

**Что хорошо.**
- Сильное разделение evidence, approval и actual serving state.
- Чётко защищает от false green: notification, stale deploy, printed counts и inherited reports не принимаются.
- Хорошо фиксирует неизбежную ответственность владельца за irreversible release decision.

**Что плохо.**
- Почти все механизмы рассчитаны на web deploy, production branch, migrations и hosted app.
- Для Expec создаёт много ceremony вокруг операций, которых проект принципиально не должен выполнять автоматически.
- Требование owner preview после каждой phase может конфликтовать с быстрым исследовательским циклом.

**Вывод для Expec.** **Адаптировать.** Взять ordered finish gate: tests/validation → независимый review → отчёт → явный owner go, но заменить deploy/promotion на «изменение применено локально/в отдельной ветке». Push, commit и archive должны быть отдельными one-way doors, всегда остановленными до явного решения владельца. Production/migration/paid-launch блоки отложить как не применимые.

<!-- entry: 7 -->
### ship-check — phuryn/product-engineering
**Файл:** `ai-shipping/skills/ship-check/SKILL.md`
**Группа:** 9 = Верификация/шип-гейт/ship-check/independent-review

**Что делает.** Координирует полный shipping sequence и собирает reviewer-ready packet: документация, agent context, correctness/security/performance review, independent review, coverage map и launch blockers. Запускается только по явному имени, потому что пишет несколько артефактов и занимает долгую сессию.

**Из чего состоит и что значит каждый пункт:**
- **Invocation** — принимается repo path/area или весь repo; процесс не должен самовольно запускаться через обычный invocation.
- **Before step 1** — checkout проверяется через `git fetch`, upstream/`origin/HEAD`, last release; более новый commit останавливает pass и требует решения владельца. До записи ищутся docs, agent instructions и coverage map по всему репозиторию. Если system docs или coverage map уже существуют, владелец выбирает full pass с overwrite или check modes без записи.
- **Step 1: Document system** — создаются/обновляются core docs и применимые conditional docs по `document-app`/`shipping-artifacts`; они становятся intent baseline для следующих аудитов.
- **Step 2: Wire agent operating context** — из system docs выводится canonical `AGENTS.md`/`CLAUDE.md`: trust boundaries, allowed scope, guardrails и правила. Если один файл только импортирует другой, редактируется target, а pointer сохраняется.
- **Step 3: Correctness review** — применяется `code-review dimensions=correctness` с authority reconciliation и identity correlation; workers делятся по flows, не по файлам.
- **Steps 4 + 5: security/performance** — после docs security и performance audits запускаются параллельно через `static-audit`, security сверяется с documented intent. В packet сохраняется provenance моделей и rerouting.
- **Step 6: Independent unsteered review** — fresh read-only session получает только mechanical range и brief; нельзя пропустить этот шаг. Subject берётся от last release до HEAD плюс working tree, учитывая docs и instruction edits как context/change. Каждое finding вручную проверяется; round повторяется до stopping rule.
- **Step 7: Derive coverage map** — `derive-tests` связывает documented rules, существующие/proposed/guarded-live/manual tests и переводит подтверждённый finding в regression test.
- **Step 8: Shipping packet** — обязательные разделы: Documentation Inventory, Agent Context, Test Coverage, Correctness Summary, Security Summary, Performance Summary, Independent Review, Audit Provenance, Launch Blockers и Recommended Next Actions. Каждая finding содержит required evidence.
- **Notes и criterion** — packet — основание для human sign-off, не его замена; missing docs явны; generated docs считаются context, но instruction edits — обычным subject; этап 6 нельзя пропускать. Каждый packet section заполнен или помечен not run с причиной; Independent Review всегда есть; Launch Blockers пуст или именует препятствия.

**Что хорошо.**
- Даёт единый порядок, вместо того чтобы агент выбирал удобные проверки задним числом.
- Структура packet хорошо подходит для передачи одному владельцу и сохранения результата.
- Явно различает audit provenance, gaps и blockers.

**Что плохо.**
- Это orchestration web/product-release уровня, а не лёгкий skill для локального OpenSpec change.
- Принуждает к большой записи и множеству документов даже тогда, когда scope — один методологический файл.
- Начальный `git fetch` и проверка upstream не всегда желательны в изолированном или offline окружении.

**Вывод для Expec.** **Адаптировать как финальный режим, не брать целиком.** Сделать Expec-версию `ship-check` для OpenSpec change: проверить рабочее дерево, task/spec coverage, tests/lints, независимое чтение и запрет опасных действий, затем собрать короткий packet. Шаги docs/permissions/security/performance запускать только когда scope этого требует. Никогда не добавлять автоматические commit/push/archive в orchestrator.

<!-- entry: 8 -->
### shipping-artifacts — phuryn/product-engineering
**Файл:** `ai-shipping/skills/shipping-artifacts/SKILL.md`
**Группа:** 10 = Документация

**Что делает.** Определяет минимальный набор долговечных документов, который возвращает AI-built системе reviewability: что система должна делать, кто что может, где secrets и какие правила проверены. Параллельно задаёт правила местоположения, имён, индексации и честного описания отсутствующих capabilities.

**Из чего состоит и что значит каждый пункт:**
- **Locations and names** — сначала проверяются `AGENTS.md`/`CLAUDE.md`, docs folder, existing equivalents, coverage map и reports location. Используется собственное имя и структура repo, а не создаются параллельные файлы; plugin defaults (`documentation/`, `documentation/tests.md`, `reports/...`) применяются только при отсутствии setup. Перед созданием проверяется регистр имён, чтобы macOS/Windows не получили конфликтующие файлы.
- **How the set is organized** — core docs обязательны; conditional docs пишутся только при наличии capability. Отсутствующую capability фиксируют одной строкой в architecture, не пустым документом. Docs описывают текущий state, без generic theory и без датированных замен истории.
- **architecture.md** — product overview, assumptions, stack, auth/session/claims flow, trust boundaries, конкретные known risks и Related Documents index.
- **flows.md** — только security/operations-relevant journeys: actor, precondition, success; UI → server → data → job/provider/agent sequence; authz check и deny case; trust-boundary crossings; state changes, writes, emails, jobs и outbound calls.
- **permissions.md** — roles/claims, источник scope (token/DB), resource × operation × role matrix, RLS versus code checks.
- **variables.md** — Name, used-by, scope, source, rotation, risk; подтверждение, что secret не bundled client-side; pre-go-live checklist.
- **tests.md** — Existing coverage, Proposed tests и Gaps; каждая строка содержит use-case, rule, expected behavior с negative case, evidence и status. Это именно verification map, её создаёт `derive-tests`, а не `document-app`.
- **Conditional docs** — emails/cron/seo/automation создаются по capability; automation entry оформляется agent card с trigger, owner, approval, inputs/tools, hard guardrails, schema/validation/failure, side effects, logging, rate/retry/kill switch.
- **Критерий работы** — reviewer, не видевший код, должен из docs понять, кто что может, где secret и что тестируется; каждый произведённый документ индексируется в architecture; inapplicable документы отмечены одной строкой.

**Что хорошо.**
- Очень практичное различие «coverage map» и обычного testing-method документа.
- Правила names/locations защищают от дублирования и случайного overwrite.
- Agent card выделяет tool surface и hard guardrails, а не оставляет всё в prompt.

**Что плохо.**
- Core set из четырёх документов может быть избыточным для маленького CLI/методологии.
- Формат предполагает приложение с auth, data, jobs и providers.
- Не описывает естественную замену для OpenSpec proposal/design/tasks.

**Вывод для Expec.** **Адаптировать.** Использовать как принципы для `docs/skills-report`, `docs/methodology`, `AGENTS.md` и OpenSpec artifacts: собственная структура имеет приоритет, отсутствие capability фиксируется явно, coverage не смешивается с описанием. Agent card полезен для Pi/Orca workers; web-specific architecture/permissions tables — только если реально появляются такие поверхности.

<!-- entry: 9 -->
### static-audit — phuryn/product-engineering
**Файл:** `ai-shipping/skills/static-audit/SKILL.md`
**Группа:** 8 = Ревью/static-audit

**Что делает.** Явно ограничивает static audit тремя видами: security, performance и legal, запускаемыми только по запросу или на первом release. В отличие от общего review, этот skill делегирует конкретную методику reference-файлам и требует отдельный отчёт для каждого выбранного типа.

**Из чего состоит и что значит каждый пункт:**
- **Selected audit reference** — перед чтением кода открывается `references/security.md`, `references/performance.md` или `references/legal.md` для выбранного типа. Нельзя проводить аудит по памяти.
- **Audit selection** — `security`, `performance`, `legal`, `all` или `both` (security + performance). Для ad hoc запроса без типа нужно спросить, какой audit запускать. На первом release всё выполняется по whole repository; позднее audits предлагаются и запускаются по request, а timing/scope берётся из `release-gate`.
- **Invocation** — тип указывается первым, затем optional scope: path/area, `<base>..<head>` или `changes`; без scope — весь репозиторий. Пример `... static-audit both changes` проверяет security/performance рабочих изменений.
- **Критерий работы** — каждый выбранный audit имеет собственный report с cited findings и verification record, которую требует его процедура. Сам файл не содержит security/performance checklist, он только маршрутизирует к references.

**Что хорошо.**
- Не даёт называть любой grep «security audit» и требует сначала прочитать методику.
- Ясно разделяет scope и тип проверки.
- Удобно встраивается в release-gate и ship-check.

**Что плохо.**
- Сам по себе почти не даёт пользы без недоступных reference-файлов.
- Обязывает спрашивать при отсутствии типа, что плохо для fully scripted Expec workflow.
- Security/performance/legal могут не соответствовать предмету агентской методологии.

**Вывод для Expec.** **Отложить в исходном виде, адаптировать идею.** В Expec нужен более узкий `static-audit` для agent safety: опасные git-команды, prompt/tool boundary, работа с untrusted skill text, автоизменения файлов и нарушение OpenSpec. Формат выбора scope и отдельного verification report взять, но не создавать web security/performance/legal references без предметной необходимости.

<!-- entry: 10 -->
### test-harness — phuryn/product-engineering
**Файл:** `ai-shipping/skills/test-harness/SKILL.md`
**Группа:** 6 = TDD/derive-tests/test-harness

**Что делает.** Объясняет, почему зелёный тест ещё не является доказательством: harness может подключиться не к тому серверу, базе, fixture или `.env`. Skill описывает, что каждое покрытие делает real/fake, как устроен gate, как проверять regression и как не маскировать flake.

**Из чего состоит и что значит каждый пункт:**
- **One question: what does each harness fake?** Unit делает реальными pure modules и фальсифицирует DB/identity/browser; integration — development Postgres и реальные SQL invariants/races при mock identity; schema catalog — relations/functions; public/auth browser — реальный browser и development dependencies с разными уровнями identity; visual — captures вне gate; live agents — реальная model/tool surface вне gate; smoke — deployed URL без записи и последним. Для двух половин нужен harness с обеими real и compatibility suite старого клиента.
- **Gate** — full local gate в конце phase и перед deploying push: по умолчанию typecheck, unit+integration, E2E и authenticated E2E в порядке применимости. Visual, live agents и smoke находятся вне gate намеренно. Реальный script сверяется с script contract; owner может сузить gate, но причина и revisit trigger записываются. Touched tests запускаются на stage, full gate — на phase; после fix full gate повторяется.
- **Tests and docs are part of change** — integration budgetируется на round trips к реальной DB; bug fix сначала доказывается failing regression test на broken behavior, затем passing на fix. Универсальные правила проверяются property tests; behavior-preserving rewrite прогоняется на одинаковом corpus. Каждая новая/изменённая journey получает durable E2E test; деньги/real inbox остаются live/operator. Builder запускает tests, coordinator перепроверяет; изменённый test и loosened assertion явно объясняются.
- **When fix doesn’t land** — после двух fixes, которые проходят checks, но симптом не изменился, нужно остановиться и проверить модель проблемы. Сначала убедиться, что человек запускает текущий build, затем воспроизвести original symptom и сохранить его как regression. Нужна одна наблюдаемая проверка, различающая оставшиеся гипотезы.
- **Boundary tests** — data feature проверяет cross-tenant refusal, once-only/quota race, escaping untrusted content, replay/idempotency, scoped tokens, rendering каждой страницы для ролей/foreign id/signed-out, каждую DB function end-to-end и удаление полностью заполненного workspace. Нельзя тестировать production data или production credentials.
- **Reporting** — exit code берётся из log, не notification; printed counts не доказательство. Failure artifacts копируются до rerun; suites, которые не запускались, и причина называются в preview/go. Coverage map пишет тот, кто запускал gate; flake фиксируется с red и green run, нельзя лечить sleep/retry/skip. Timeout-duration считается hang, пока trace/network/log не доказали обратное.
- **Частые пропуски** — test fallback является bug disguise; substring может пройти dead branch; новая precondition должна быть seeded во всех real-instance harnesses; sign-in тестируется как новый пользователь без сохранённой credential; reused server может быть старым build; `.env` разработчика не является shared contract; DOM assertion не заменяет geometry/visual capture; внешний worker не должен трогать fixtures.
- **Files and layout** — references описывают harnesses, bug rules, captures, vendor surfaces, external creates и coverage map. Suggested dirs: `tests/unit`, `integration`, `e2e`, `visual`, `live`, `smoke`; scripts `typecheck`, `test`, `e2e`, `e2e:auth`, `gate`, `visual`, `agents:live`, `smoke` — только предложения, не обязательные имена.
- **Критерий работы** — реально запущены tests, touched/full gate по нужному уровню, exit code прочитан; новый test находится в harness с правильным Runs; coverage map отражает фактический run.

**Что хорошо.**
- Сильный акцент на семантике harness, а не на числе тестов.
- Полезные правила против stale server, developer `.env`, fallback assertions и скрытого flake.
- Имеет явный stop condition после двух неработающих fixes.

**Что плохо.**
- Много деталей про Next.js/Supabase/Clerk/Playwright, которые не переносятся в shell/OpenSpec напрямую.
- Full gate и authenticated mile могут быть невозможны для проекта без приложения.
- Большой reference corpus делает skill тяжёлым для коротких задач.

**Вывод для Expec.** **Взять ядро.** Определить Expec harness: unit для shell-функций, integration для CLI с временным repo, end-to-end для полного workflow, manual для owner-only go. Обязать проверять, что тесты работают в правильном checkout и не выполняют commit/push/archive. Сохранить exit-code discipline, regression-before-fix и двух-fix stop rule; web-specific harnesses отложить.

<!-- entry: 11 -->
### agent-instructions — phuryn/product-engineering
**Файл:** `agent-harness/skills/agent-instructions/SKILL.md`
**Группа:** 14 = Окружение агента/инструменты

**Что делает.** Проектирует `AGENTS.md`/`CLAUDE.md` как маршрутизатор правил, а не как длинную manual. Правило считается действующим только в момент применения: entry file ведёт к router row, та — к operative file, а operative file — к evidence.

**Из чего состоит и что значит каждый пункт:**
- **Основной принцип** — правила, зависящие от памяти в decisive moment, переводятся в test/script/required argument. Entry file должен маршрутизировать каждую сессию; его надо поддерживать при каждом release и исправлять с receipt.
- **Shape: chain, not manual** — root/entry содержит только то, что нужно каждой сессии; `when you are…` rows ведут к процедуре; docs/skills содержат глубину; receipts/tables — evidence. Нельзя дублировать workflow content вверх: копия drift-ит. Каждый новый reachable file добавляется в цепочку.
- **Entry file: two sections** — Section 1: mechanics, ownership/auth, threat model, stack, testing/delivery, router и maintenance. Section 2: identity конкретного продукта, users, shape, scope, data constraints и короткий status. Mechanics и product choices разделены; текущая сессия > product entry > user instructions > skill defaults. Выбор owner-а, builder/reviewer/fallback, review bar и go фиксируется один раз.
- **Load rules** — хранится один master; `CLAUDE.md` либо отсутствует, либо первой строкой импортирует `@AGENTS.md`. Учитывается лимит контекста (первые 32 KiB Codex, если config не изменён), после изменения fresh session цитирует уникальное правило. Платформы могут генерировать файлы, поэтому вторую unowned instruction file нужно не допускать.
- **Router** — таблица из `When you are…`, `The rule that applies`, `Open`. Формулировки используют слова пользователя: «pushing a branch that deploys», «fixing a bug», «touching sign-in», а не topic labels. В rule помещается именно легко пропускаемое условие, open column содержит конкретный file и section. Каждая новая task заново открывает matching rows после compaction.
- **Where each thing goes** — entry: unconditional context; area file: момент-specific procedure; installed skill: reusable method; product docs: procedures/gotchas; evidence: receipts/postmortems; plan: current status; release history: shipped state; decision log: options and choice; backlog: deferred work. Repeated product work превращается в script с command в router.
- **Always-on rules** — не более примерно десяти коротких bullets; правило допускается только если действует после classification, не ловится router row, приносит материальный вред, уже пропускалось и не автоматизируется. Новое правило заменяет/ужимает старое.
- **Budgets** — `budgets.json` и `check_budgets.py` задают word count; один in/one out, только owner удаляет rule text. Каждая добавленная rule имеет receipt/date и при необходимости review month. Длинный файл, который никто не читает, не считается защитой.
- **Prose vs code** — сначала спрашивается, зависит ли compliance от памяти. Если да, используется hook/validation/test/required argument; prose оставляется для taste/judgement.
- **Working rules** — сначала читать instruction file, применять skill defaults без лишних вопросов, получать owner go перед irreversible/outward-facing действиями, не вести play-by-play, писать commit message через heredoc, фиксировать исключения, сообщать docs/code disagreements и включать tests/docs в change.
- **Two passes** — на release прочитать file сверху вниз, убрать status narrative, проверить reachability; после mistake немедленно улучшить code/route/rule с receipt и проверкой. Один pair status/log не заменяет durable docs.
- **Writing a rule** — сначала cite violation, затем выбрать code/instruction/judgement, заменить/generalize существующую rule вместо accretion, датировать platform facts.
- **Repository skills** — собственные skills должны быть general; product-only facts остаются в repo. Platform observations получают date и должны reverify.
- **Files/commands** — `scripts/check_reachable.py <repo>`, `--scope`, `--why`; `scripts/check_budgets.py --root <repo>`. References: skeleton, router, maintenance, prose-vs-code, working-rules.
- **Критерий работы** — fresh session может по entry file понять, какую rule открыть в момент действия; каждая rule имеет receipt; нет недостижимых docs и over-budget files.

**Что хорошо.**
- Почти идеально совпадает с потребностью Expec в маршрутизации OpenSpec и agent workflows.
- Превращает длинные инструкции в discoverable chain и защищает от instruction drift.
- Сочетает progressive disclosure с проверяемыми budgets/reachability.

**Что плохо.**
- Сложная maintenance-модель требует дисциплины и дополнительных scripts.
- Правило «только owner удаляет текст» может тормозить экспериментальный проект.
- Часть наблюдений о конкретных версиях Claude/Next/Codex нужно будет отдельно проверять и не переносить как факт.

**Вывод для Expec.** **Взять и сделать базовым.** Это наиболее подходящий skill для проекта: один entry `AGENTS.md`, router rows для OpenSpec propose/apply/archive, review, tests и handover, а также явные правила «нет auto-commit/push/archive». `check_reachable.py` и budget checker стоит адаптировать; продуктовые choices Expec записывать один раз, не копировать в каждый skill.

<!-- entry: 12 -->
### flight-deck — phuryn/product-engineering
**Файл:** `agent-harness/skills/flight-deck/SKILL.md`
**Группа:** 14 = Окружение агента/инструменты

**Что делает.** Даёт устойчивое состояние для длинных сессий, background jobs, делегированных builds и review rounds. Источник истины — короткий `STATUS.md`, исторический `LOG.md` и owner page; статус не должен превращаться в пересказ чата.

**Из чего состоит и что значит каждый пункт:**
- **Two files / per area** — `STATUS.md` переписывается in place и содержит только current truth: RESUME, RUNNING NOW с PID/log/wait, QUEUED, BLOCKED и unblock, HELD, AWAITING person, короткий DONE, EVIDENCE с числами и STANDING RULES. `LOG.md` только append-only: решения, corrections, dead ends и why.
- **Owner’s page** — при наличии Artifact tool создаётся page/database; иначе `OWNER.md` по шаблону. Она показывает короткий phase/milestones, максимум три строки recent/in-progress/next и только asks, требующие decision/go/owner-only task. Каждый ask содержит what/where/why only owner/recommendation/next action; secrets не собираются.
- **Reading/consuming answers** — перед действием записывается decision, item и answer удаляются одной записью, затем выполняется action; gate очищается только go в chat. Один ответ не обрабатывается дважды; scheduled run только записывает/удаляет answer, но не проходит gate. Проверка идёт на stage boundary, пока job/review работает, перед концом turn и после compaction.
- **Rule that makes it work** — `STATUS.md` обновляется при каждом state change, owner page — на milestone/stage/phase/new ask; timestamps читаются заново. Статус короткий, evidence записывает измерение, command, number и verdict, а не только conclusion. В `LOG.md` фиксируются часы, review rounds, findings, added lines и usage.
- **Where to put** — pair per area, не per repo; completed initiative archive-ится в new folder при появлении new scope; persistent files остаются вне temp и cross-link-ятся. Несколько repositories одной effort могут иметь одну pair.
- **After compaction** — сначала читается STATUS, затем последние decisions LOG; процессы сверяются с reality. Fresh builder session используется для stage, coordinator продолжает work; перед фазой/close сравнивается версия loaded skills и перечитываются установленные files.
- **When not to use** — короткая single-shot task в один context window не требует overhead; delegating даже одну phase обычно уже оправдывает flight deck.
- **Критерий работы** — после compaction один прочитанный status board показывает running/blocked/owner и совпадает с disk/process reality.

**Что хорошо.**
- Прямо решает проблему stale memory и «похожего на правду» summary.
- Разделяет current state, history и owner decisions.
- Требует числа и exit codes, что полезно для отчётов о тестах и делегировании.

**Что плохо.**
- Для одновладельческого Expec это может быть лишняя page/database инфраструктура.
- Strict update при каждом state change создаёт заметную операционную нагрузку.
- Удаление consumed answers лишает истории, если decision log не поддерживается аккуратно.

**Вывод для Expec.** **Адаптировать.** Взять минимальный `STATUS.md`/`LOG.md` для длинных OpenSpec и Orca runs; `OWNER.md` использовать только когда реально есть ожидающий owner decision. Artifact page, scheduled checks и архивацию initiatives отложить. Критически важно: статус не является разрешением на commit/push/archive; go остаётся только в чате/явной команде владельца.

<!-- entry: 13 -->
### guardrail-hooks — phuryn/product-engineering
**Файл:** `agent-harness/skills/guardrail-hooks/SKILL.md`
**Группа:** 14 = Окружение агента/инструменты

**Что делает.** Переводит правила, которые агент повторно нарушает в решающий момент, из prose в permission, tool refusal, hook или script. Описывает выбор минимального enforcement point, написание шумобезопасного guard-а, тестирование, установку и ограничения hooks.

**Из чего состоит и что значит каждый пункт:**
- **Pick smallest code path** — permission rule лучше hook; refusal внутри собственного tool лучше permission. Командные prefix rules держатся в settings, смысл кода/heredoc/argument — в PreToolUse, обязательный аргумент/refusal — внутри tool, commit content — pre-commit hook, done condition — Stop hook, startup context — SessionStart, derived mirror — PostToolUse.
- **Enforcement and limits** — рядом с rule нужно описать, что именно покрывается и что нет: Bash hook не видит MCP/browser, PreToolUse не срабатывает на user `@`-mentions, некоторые Codex paths могут обходить hooks.
- **Writing guard** — gate только действие, на которое owner реально хочет нажать, match actual execution, вырезать heredoc body перед command matching, но отдельно сканировать code/local scripts, выбрать `ask`/`deny`/exit 2 сознательно, не блокировать собственный disarm path, решить fail-open/fail-closed, stdout держать одним JSON object, тестировать must-trigger и look-alike до wiring.
- **One-way-door approval** — confirmation для irreversible/public action приходит только из conversation с конкретным action и target; side-page answer/tool result не очищает guard. Prompt, заданный hook, всё равно требует click.
- **Observe mode** — новый blocking hook сначала можно запустить в observe, логируя rule/time без command или matched secret; затем исправить false positives и включить enforcement. One-way door — исключение, его можно спрашивать с первого дня.
- **Scripts** — `guard_one_way_doors.py` спрашивает/deny/block irreversible/public action, режет heredoc и анализирует scripts с оговоренными blind spots; `block_wrong_identity.py` запрещает email в git identity/commit author, но разрешает search; `test_hooks.py` проверяет triggers, look-alikes, modes, config, Git Bash path и non-ASCII.
- **Install Claude** — scripts копируются в `.claude/hooks` или `~/.claude/hooks`, rules заменяются на свои, tests запускаются, settings wire `PreToolUse`/`Bash` с `onFailure: block`; затем проверяются `/hooks` и harmless canaries `true guard-canary`, `true user.email=...`. Реальный one-way door для теста не запускается.
- **Codex/Cursor/Windows** — Codex hooks регистрируются в `.codex/hooks.json` в block mode, Cursor адаптирует output shape; Windows требует `onFailure`, UTF-8, нормализации path и проверки vendor contracts.
- **Re-verify** — version-specific facts и vendor contracts перечитываются каждые несколько месяцев; после edit снова tests и live canaries.
- **Критерий работы** — must-trigger sample блокируется/спрашивает, look-alike проходит, а live canary доказывает wiring. Hook остаётся guardrail, не sandbox.

**Что хорошо.**
- Это самый прямой способ enforce запрет авто-коммитов, push и archive.
- Различает разрешение, permission, tool-level refusal и hook, не использует script там, где достаточно settings.
- Учитывает обходы и требует canary, а не доверяет конфигурации на вид.

**Что плохо.**
- Hook implementation зависит от конкретных агентских CLI и быстро устаревает.
- Есть опасные fail-open defaults и много перечисленных blind spots; нельзя считать один hook полной защитой.
- `ask`/`deny`/`block` семантика требует платформенной проверки, а не копирования примера.

**Вывод для Expec.** **Взять в приоритетном порядке.** Для Expec сделать guard на `git commit`, `git push`, `openspec archive`, destructive cleanup и внешние Orca operations; по умолчанию block, не auto-approve. Добавить tests на harmless canaries и явный owner command. Для tools, которые управляет сам Expec, предпочесть встроенный refusal; документировать blind spots и не считать prompt-only запрет достаточным.

<!-- entry: 14 -->
### handover — phuryn/product-engineering
**Файл:** `agent-harness/skills/handover/SKILL.md`
**Группа:** 14 = Окружение агента/инструменты

**Что делает.** Пишет короткую стартовую записку для свежей сессии, предварительно сверяя память с disk, git и process reality. Цель — дать следующему агенту конкретное первое действие, а не красивую историю предыдущей работы.

**Из чего состоит и что значит каждый пункт:**
- **Step 1: Reconcile** — проверяются `git status`, branch, commits текущей сессии и touched files; каждый background job/server/watcher/build получает status и exit code; plan/status/backlog/previous handover исправляются, если противоречат диску. Inherited report и memory считаются claims.
- **Step 2: Write** — обязательные секции: Objective, Where it stands (built/committed/pushed/deployed), Evidence с command/exit code/number/verdict, Left to do в порядке, Open decisions с options/recommendation/owner, Where things are (branches/worktrees/files/logs/URLs/processes) и Next action. Unverified facts так и помечаются; secrets не записываются.
- **Step 3: Put it where project keeps it** — сначала используется собственный convention, затем один root `HANDOVER.md`; для long/multi-session/background work используется `flight-deck`, а не одиночная заметка.
- **Step 4: Tell owner** — note заканчивается точной starting line вроде «Read `HANDOVER.md` and start from next action», плюс остающиеся processes и способы остановить их.
- **Критерий работы** — fresh session только по note понимает purpose, verified/unverified, next action и running state.

**Что хорошо.**
- Требует evidence и reconciliation перед записью, а не копирования memory.
- Хорошо подходит для handoff между Pi/Orca и длинных OpenSpec phases.
- Явно отделяет owner decisions от действий, которые агент может сделать сам.

**Что плохо.**
- При короткой задаче это дублирует обычный итог и создаёт extra file.
- Не задаёт формат связи с OpenSpec task statuses или текущим todo list.
- Может содержать опасный `pushed/deployed` status, если агент не проверит его independently.

**Вывод для Expec.** **Взять с упрощением.** Использовать `HANDOVER.md` для смены Pi/Orca или compaction: objective, spec/change, current status, evidence, remaining tasks, owner decisions и next action. Поля `committed/pushed/archived` должны быть explicit и verified; handover никогда не является разрешением на эти действия. Для коротких задач достаточно финального отчёта без файла.

<!-- entry: 15 -->
### retro — phuryn/product-engineering
**Файл:** `agent-harness/skills/retro/SKILL.md`
**Группа:** 13 = Мета/ретро

**Что делает.** Превращает проблемы одной сессии в проверяемое изменение setup: hook, script, instruction route или более точную rule. Это не список общих lessons learned, а короткий цикл «инцидент → причина → изменение → проверка».

**Из чего состоит и что значит каждый пункт:**
- **Step 1: List what actually happened** — записываются только friction этой сессии с моментом: owner correction, пропущенная известная rule, повторная/отменённая работа, ошибочное assumption, failed tool/command/workaround или ожидание владельца. Успехи и будущие догадки не включаются.
- **Step 2: Find cause** — причины классифицируются как Missing (добавить в entry или moment-specific file), Present but not met (починить route или code), Tool gap (починить script/check), Skill advice (override в project instructions с названием skill) или One-off (ничего не менять).
- **Step 3: Fix code first** — если compliance зависит от памяти, сначала script/hook/validation/required argument/test; затем улучшить существующую instruction/route; новую rule добавлять только с receipt/date. Правило помещается в fire point, а entry file получает index. Area file перечитывается на каждой задаче.
- **Verification** — reversible repo changes проверяются там, где применяются: hook получает must-trigger и must-not-trigger samples, новый/rewired hook — live canary; unchecked fixes честно помечаются. Нельзя запускать реальную one-way door ради теста. Global/user settings не меняются без разрешения владельца.
- **Skill correction** — если внешний skill ошибочен или неполон, correction хранится в project instructions, а не в vendor copy. Upstream issue создаётся только по запросу владельца; предложение содержит receipt и replacement text без секретов/hostnames/ids.
- **Report** — одна строка на item: incident, cause, fix, verification; «no setup change warranted» допустимо. Guard не должен спрашивать слишком часто.
- **Критерий работы** — каждый change имеет конкретный момент происхождения и проверен; следующая сессия не повторяет ту же friction.

**Что хорошо.**
- Не превращает ретро в бесполезный список пожеланий.
- Правильно предпочитает code enforcement prose и требует receipt.
- Особенно полезен для развития Expec-процесса на реальных сбоях.

**Что плохо.**
- Предполагает, что каждую friction нужно превращать в setup change, хотя некоторые относятся к плохой постановке задачи.
- Не даёт отдельной защиты от overfitting одной случайной ошибки в слишком жёсткий hook.
- Требует помнить и фиксировать точный incident moment.

**Вывод для Expec.** **Взять.** После важных OpenSpec/agent runs делать короткое retro, особенно если агент нарушил запрет commit/push/archive, проверил не тот файл или повторил failed fix. Сначала исправлять guard/script, затем router/AGENTS; upstream skills не редактировать. Owner-only decisions и общая методология должны оставаться под контролем одного владельца.

<!-- entry: 16 -->
### windows-agent-shell — phuryn/product-engineering
**Файл:** `agent-harness/skills/windows-agent-shell/SKILL.md`
**Группа:** 14 = Окружение агента/инструменты

**Что делает.** Собирает Windows-specific traps для coding agents: Git Bash, PowerShell, cmd, path rewriting, quoting, encodings, CRLF, background processes и version-dependent CLI behavior. Метод — сначала измерить реальную invocation, затем объяснять различия.

**Из чего состоит и что значит каждый пункт:**
- **Know shell** — Claude Bash на Windows может идти через Git Bash или PowerShell; shell hooks имеют аналогичную зависимость; PowerShell 5.1 и 7 различны. Аргументы измеряются `probe_argv.py`, а не угадываются.
- **Paths** — использовать forward slashes и uppercase drive; предотвращать Git Bash path conversion для native programs (`MSYS_NO_PATHCONV=1`); переводить `/c/x` в `C:/x`; не track-ить generated files с host separators; проверять junctions перед удалением `node_modules`/worktree.
- **Arguments/quoting** — backticks в `git commit -m` становятся command substitution; PowerShell может split-ить `-c.foo=bar`; native stderr может стать terminating error; empty env var в PowerShell удаляется и dotenv подставляет секрет обратно; длинные PowerShell scripts запускать через Bash с `-File`.
- **Encoding/line endings** — нельзя редактировать UTF-8 через PowerShell 5.1 `Get-Content`/`Set-Content`; применяются agent file tool или `--body-file`; `check_text.py` выявляет mojibake/BOM/CRLF/invalid UTF-8 и умеет `--fix-crlf`. Python pipes на Windows нужно перевести на UTF-8. `git ls-files --eol` проверяет tracked CRLF.
- **Auto mode** — paths/targets делают literal, используются `npm --prefix`, `git -C`, absolute script paths и `--cwd`; auto-mode/effective settings читаются из user settings, `$defaults` не теряется, denial reason проверяется в `/permissions`.
- **Background servers** — останавливается process tree по PID/port, а не shell wrapper; на Windows может использоваться `taskkill /PID /T /F`; после stop проверяется, что port свободен.
- **Works here/breaks there** — third-party CLI version является частью invocation; target probe выполняется на target machine, exit code важнее stdout, старый contract моделируется в fake. Новое значение существующего message field требует capability handling; dev tools и GNU/coreutils differences фиксируются в tests.
- **Re-verify и files** — version-specific facts retest-ятся и даты обновляются. `scripts/check_text.py`, `probe_argv.py`, `references/troubleshooting.md` — основные артефакты.
- **Критерий работы** — probe показывает, что программа получила правильные arguments, paths и text, а shell означает то же самое, что предполагал агент.

**Что хорошо.**
- Практическая защита от тихих ошибок, особенно command substitution и encoding corruption.
- Отделяет shell facts, которые нужно измерять, от общих рекомендаций.
- Полезен для cross-platform agent harness и CI.

**Что плохо.**
- Для macOS/Linux-only Expec большая часть не нужна.
- Много датированных утверждений о версиях требуют регулярного внешнего reverify.
- Набор scripts может быть избыточен, если Expec не запускается на Windows.

**Вывод для Expec.** **Отложить до Windows-поддержки, взять два универсальных принципа сейчас.** Уже сейчас запретить `git commit -m` с непроверенным shell text и использовать file-based command bodies; проверять реальные exit codes и background process state. Остальные Windows scripts подключить только при заявленной поддержке Windows, не засоряя AGENTS неприменимыми правилами.

<!-- entry: 17 -->
### delegation — phuryn/product-engineering
**Файл:** `agent-teams/skills/delegation/SKILL.md`
**Группа:** 5 = Реализация/делегирование

**Что делает.** Описывает делегирование как партнёрство: coordinator передаёт цель, ограничения и доказательство успеха, а не только механическую команду. Skill также разграничивает, что нельзя отдавать delegate, как выбирать model/CLI, как вести parallel work и как проверять handoff.

**Из чего состоит и что значит каждый пункт:**
- **Brief as goal/context/proof** — delegate должен знать, чего хотят достичь и для кого, какие constraints и traps действуют, и как результат будет доказан. Это позволяет ему оспорить лишний шаг, а не слепо выполнить «change X to Y». Длинные briefs кладутся в file; используются ranges, а не устаревающие pinned commits.
- **Read CLI reference** — перед brief и первым вызовом читается reference выбранного CLI. Для independent review применяется fresh reviewer protocol; model, effort и fallback не угадываются.
- **What never delegates** — product intent, accept/reject review findings, production credentials, deploy/push/migration/provider settings/secrets/persistent workers и final verification остаются у session agent/owner. Builder может запускать development tests в своей boundary, но coordinator сам проверяет tests, typecheck, gate и smoke и сам решает stage done.
- **When worth handoff** — механическую точечную правку делает coordinator; delegate нужен для exploration, uncertain mechanism, real coverage или traps. Если brief почти равен diff, писать самому. Маленький build без writes останавливается; latency оправдана только parallelism.
- **Brief contents** — goal/decision, binding constraints/do-nots, proof/done-when и test access. Builder должен проверить все existing pages/functions, затронутые stage, а не только собственный diff; blocked checks помечаются «written, not run».
- **Peer discussion** — peer подключается до фиксации framing, получает target/audience, facts, draft, rejected options и uncertainty; идёт 3–8 specific turns до convergence, после чего owner получает один результат или явный deadlock.
- **Choosing delegate** — Claude subagent хорош для repo context; Codex — builder/reviewer; Grok — different family; headless Claude — fresh context; Gemini — peer/second opinion с caveat. Builder и reviewer не смешиваются; session, написавшая code, не clears it.
- **Models and effort** — model задаётся явно, tier выбирается по reasoning bottleneck; top tier — architecture/adversarial/taste; cheap — mechanics; нужно проверять фактически использованный effort/model и reroute вверх, если child не справился.
- **Several agents** — parallelise по evidence, не impatience; два writer-а не работают в одной tree; для concurrent writers — separate worktrees, integration branch и coordinator tests after merge. Учитываются shared fixtures/accounts/db, migrations timestamps и sequential review rounds. Review bottleneck важнее build fan-out.
- **While running** — coordinator не редактирует delegate tree; long runs detached with completion marker; time split измеряется по model/gate/review/wait, а не угадывается.
- **When it comes back** — handoff проверяется по disk/status/timestamps; delegated diff read before trust; tests rerun самим coordinator; coverage/status evidence переписывается из своих runs; commands for owner выполняются coordinator, если возможно. Product decision objections передаются owner отдельно; handoff получает dated status line.
- **Критерий работы** — coordinator может независимо проверить delegate report и не повторяет ни одного непроверенного результата; ready-to-test означает реально подготовленную surface без hidden setup.

**Что хорошо.**
- Очень хорошо защищает ownership одного владельца и отделяет build от verification.
- Brief с целью и proof даёт delegate пространство для judgement, но не снимает constraints.
- Сильные правила против двух writers в одной tree и против доверия к чужим test counts.

**Что плохо.**
- Полная модель CLI/reference/worktree/parallel integration сложна для маленькой команды.
- Требование запускать каждую команду владельцу может стать bottleneck, если формализовать без исключений.
- Встроенные рекомендации по моделям/CLI завязаны на внешнюю экосистему.

**Вывод для Expec.** **Взять.** Это хороший базовый protocol для Pi/Orca: delegate получает objective, OpenSpec constraints, do-not list и done-when; не получает права commit/push/archive. Один владелец сохраняет product decisions, secrets, integration и final verification. Для небольших задач применять критерий «brief почти как diff — делаю сам», для parallel writers — отдельные worktrees, для review — свежий независимый агент.

<!-- entry: 18 -->
### work-humanizer — phuryn/product-engineering
**Файл:** `work-humanizer/skills/work-humanizer/SKILL.md`
**Группа:** 10 = Документация

**Что делает.** Редактирует AI-звучащий текст так, чтобы он был написан конкретным человеком для конкретного читателя, не меняя факты, certainty, speaker и commitments. Skill различает rewrite mode и interview mode и требует финальный fact/mechanical audit; он прямо предупреждает, что переписывание моделью не гарантирует «необнаружимость AI».

**Из чего состоит и что значит каждый пункт:**
- **Measured premise** — читатель замечает uniform rhythm, generic claims и emphasis без информации; detector видит composition, а не отдельные слова. Собственная фраза автора является главным human signal, а specifics (numbers, names, dates) нельзя придумывать. Детектору ничего не обещают.
- **Pick mode** — rewrite mode по умолчанию, когда дан текст; interview mode по просьбе или когда operational facts недостаточны и без author-specific details любой мог бы написать то же. В interview задаётся один раунд максимум из пяти дешёвых вопросов, каждый с quoted line, которую ответ заменит.
- **Interview mode** — вопросы про real example, number, name, event, actual opinion и what tell a friend. После ответов сохраняются wording/order/odd choices автора; AI draft — только checklist, skipped question даёт plain sentence или cut, не invention.
- **Notes/voice memo** — notes автора — основной материал и skeleton: сохраняются claim order, because/so, examples и whole sentences. AI draft может добавить только подтверждённый пункт; every fact/commitment/caveat из notes должен survive, факт только из AI draft optional и не может быть единственным основанием.
- **Rewrite mode steps** — определить genre/reader/job и answer-first или evidence-first; выписать все facts/certainty; положить draft aside и написать fresh; сохранить claim, убрать formula; cut/fix; выровнять rhythm; запустить final checks. Нельзя редактировать AI sentence in place так, чтобы сохранить его skeleton.
- **What must not change** — strength/qualifiers (`could`, `typically`, `remaining`), reasons/conditions, actor ownership и certainty. Нельзя делать vague claim ещё vaguer или добавлять eligibility, benefits, causes, promises, `only/every/always/guaranteed`.
- **Tells** — убираются contrast nobody made, colon reveal, restating closers, aphorism/triad stacks, fragments, invented metaphors, explaining reader implications, generic marketing adjectives, vague authority, stacked hedges, filler transitions, synonym cycling, uniform sentence/openers, em/en dash, semicolon, bold label paragraphs, empty labels, excess exclamation и chat residue. При этом не создаются fake typos, slang, jokes или artificial personality.
- **Sound like person** — contractions обычно допустимы, speaker сохраняется, verbs plain, ownership active, warmth остаётся в личном жанре, register соответствует жанру; technical vocabulary, product names, human details и genre conventions сохраняются.
- **Genre notes** — Slack/DM answer first; cold email имеет one specific reason и one ask; social post concrete line first без engagement bait; release note — change/audience/action/numbers; landing page — outcome/how; docs/PRD/policy — plain precise structure.
- **Final checks** — sentence-by-sentence fact audit в обе стороны; search em dash/en dash/semicolon/tells; не больше одного crafted line; rhythm/openers; read aloud as writer; length короче padded input или примерно такая же, если padding нет. Return final text; при запросе — до пяти bullets и указание, где нужен real specific.
- **Критерий работы** — careful reader не видит model origin, а все claims/numbers/commitments unchanged. Это claim о качестве редактирования, не обещание detector score.

**Что хорошо.**
- Очень жёстко защищает factual fidelity и силу утверждений, что важно для методологических документов.
- Полезно различает редактирование операционного текста и интервью для авторского материала.
- Финальный fact audit и запрет на добавление «очевидных» причин предотвращают незаметное искажение.

**Что плохо.**
- Значительная часть правил оптимизирована под английскую прозу и англоязычные AI tells.
- Некоторые рекомендации («contractions», detector composition) плохо переносятся на русские технические документы.
- Rewrite-from-scratch может нарушить установленный формат отчёта, если не поставить структуру выше стилистической гладкости.

**Вывод для Expec.** **Адаптировать.** Взять как редакторский слой для русских отчётов, README, handover и release notes: факты, имена, команды, status и certainty не менять; убрать пустой маркетинг и повторы. Не применять rewrite mode к OpenSpec-артефактам механически: сначала сохранить обязательные headings, scenario syntax и traceability. Interview mode не нужен для заданий, где пользователь уже дал полный operational source; для авторских/публичных текстов — полезен.
