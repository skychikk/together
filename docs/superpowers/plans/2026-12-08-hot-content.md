# v38: новые тексты 18+ — план

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** дописать ≈ 800–1000 новых, чуть более откровенных вопросов и заданий в конец всех списков 18+.

**Architecture:** только данные — Swift-массивы в `App/*.swift`. Логика и экраны не меняются. Проверка на повторы — скрипт Python вне репозитория (scratchpad).

**Tech Stack:** Swift (сборка только GitHub Actions), Python 3 для проверки.

**Spec:** `docs/superpowers/specs/2026-12-08-hot-content-design.md`

## Global Constraints
- Только дописывать в **конец** массива; ни один старый элемент не меняется и не удаляется.
- Тип элемента тот же, что у массива (строка, пара `(String, String)`, `Games.Guess`, `(name:, text:)`, `(emoji:, text:)`).
- Без насилия, принуждения, третьих лиц, алкоголя/веществ, без унижения; нейтральные формы «(а)».
- Количество — по таблице в spec, ±20 %.
- Ветка `together-v38` от `together-v37`, сборка `codex/together-v38`.

## Review Focus
1. Почти-повтор другими словами в соседней игре → скрипт `dupes.py` (сходство ≥ 0.8) должен ничего не найти.
2. Кавычки «»/`"` и `\` внутри строк ломают Swift → после правок `grep -c '\\"'` по новым строкам = 0, сборка зелёная.
3. «Тайная миссия» берёт миссию `day % missions.count` → в день обновления миссия может смениться; допустимо, сказать Владу.
4. `Games.order(section, count:)` пересчитает порядок текущего круга, ответы сохранятся по номерам → сказать Владу, что порядок вопросов в начатом круге перемешается один раз.
5. «Ставки» (`Games.Guess`) — у каждого нового вопроса варианты ответа в том же формате, что у соседей.

---

### Task 1: Скрипт проверки повторов
**Files:** Create: `<scratchpad>/dupes.py` (не в репозитории)
- [ ] Читает `App/Games.swift, AdultQuiz.swift, AdultMore.swift, AdultPlay.swift, MoreGames.swift, NightGames.swift, RoomMore.swift, DuoGames.swift, HotGames.swift`, достаёт все строковые литералы длиной ≥ 12 символов, нормализует (нижний регистр, без пунктуации и «(а)»).
- [ ] Печатает пары с `difflib.SequenceMatcher.ratio() ≥ 0.8`, где хотя бы одна строка — новая (сравнение с `git show together-v37:<file>`).
- [ ] Прогон на v37 без изменений: новых строк нет → вывод пуст.

### Task 2: `App/Games.swift`
Вопросы 18+ (+50), never (+60), rate (+30), hotTruths/hotDares (+35/+35), hotPicks (+40), hotWho (+20), hotGuesses (+25), fantasies (+25).
- [ ] Дописать; `python dupes.py` → пусто. Commit.

### Task 3: `App/AdultQuiz.swift`
thisOrThat (+20), phrases (+15), more (+15), blitz (+30), bets (+15).
- [ ] Дописать; `dupes.py` → пусто. Commit.

### Task 4: `App/AdultMore.swift`, `App/MoreGames.swift`
secretWishes (+20), recall (+15), dreams (+15), coupons (+15), teases (+20); wild (+15).
- [ ] Дописать; `dupes.py` → пусто. Commit.

### Task 5: `App/NightGames.swift`, `App/RoomMore.swift`, `App/DuoGames.swift`, `App/HotGames.swift`
poses (+30), commands (+15), missions (+14), колода ночи (+15); wheel (+12); Path adultTasks (+10), Memo hotFaces — не трогать (пары карт = 8); mineTasks (+20), bombQuestions (+15), bombTasks (+8).
- [ ] Дописать; `dupes.py` → пусто. Commit.

### Task 6: Сборка и отчёт
- [ ] Push `together-v38:codex/together-v38`, дождаться `conclusion: success` (при ошибке — исправить по логу).
- [ ] CLAUDE.md: v38 собрана, что добавлено. Commit + push.
- [ ] Владу: ссылка на сборку, что проверить (новые вопросы в 3–4 играх, старые ответы на месте), пункты 3–4 из Review Focus.
