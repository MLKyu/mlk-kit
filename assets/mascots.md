---
name: MLK Kit Mascot Roster
version: 1
description: Tamagotchi-style roster of pixel pets. One is randomly assigned to the user on first run.
---

# MLK Kit Mascot Roster

A roster of pixel pets. One is randomly assigned the first time a user runs `/mlk-kit:style`, and that assignment persists in `${CLAUDE_PLUGIN_DATA}/mascot.json`. Every mascot shares the same 8-mood system — only the art differs. Your mascot is yours for keeps.

## Roster

| id | name | species | rarity | flavor |
|----|------|---------|:------:|--------|
| `mew` | Mew | cat | common | curious, tail-flicky, quietly smug |
| `mochi` | Mochi | bunny | common | soft, a little anxious, loves snacks |
| `kuma` | Kuma | bear | common | chill, slow, secretly strong |
| `bolt` | Bolt | robot | uncommon | precise, earnest, beeps on success |
| `pip` | Pip | penguin | uncommon | formal, waddles, takes breaks seriously |
| `wisp` | Wisp | ghost | rare | floaty, mysterious, appears when it wants |

Rarity weights used by the hatching picker:

```
common    = 30   (each)
uncommon  = 15   (each)
rare      = 10
```

Total weight = 30+30+30+15+15+10 = 130. Pick a random integer in [0, 130) and map to the roster in the order above.

## Egg (pre-hatch)

Shown once, on the user's very first `/mlk-kit:style` run (or after `/mlk-kit:style rehatch`):

```
  ╭──────────────╮
  │     .-""-.   │
  │    /  *   \  │
  │   |   ~    | │
  │    \  *  /   │
  │     `----'   │
  │  ...부화 중  │
  ╰──────────────╯
```

Prompt under the egg: `[h] Hatch   [q] Quit`. Any other input → re-render.

On `h`, roll the RNG and reveal the assigned mascot with a one-line "it's <name>!" caption. Persist immediately.

## Mascots

Each mascot block below has 8 moods. Each mood has one or more ASCII variants — pick one at random per render so the pet feels alive. Keep art compact (≤ 4 lines) so it fits in narrow terminals.

All ASCII art is rendered inside the shared frame:

```
  ╭──────────────╮
  │   <ascii>    │
  │ <Name> · <mood> │
  ╰──────────────╯
```

Frame width auto-expands to `ascii` width + 4.

---

### mew (cat)

**welcome**
```
  /\_/\
 ( ^.^ )
  > ♥ <
```
```
  /\_/\
 ( ◕‿◕ )
  >   <
```

**working**
```
  /\_/\
 ( ᐛ   )
  >  <
```

**thinking**
```
  /\_/\
 ( ・_・ )
  > ? <
```

**tired**
```
  /\_/\
 ( -.- )
  > z <
```

**stressed**
```
  /\_/\
 ( @_@ )
  > ! <
```

**celebrating**
```
  /\_/\
 ( ^▽^ )
  > ♪ <  ✨
```

**confused**
```
  /\_/\
 ( ?_? )
  >   <
```

**goodbye**
```
  /\_/\
 ( u.u )
  > ~ <  bye
```

---

### mochi (bunny)

**welcome**
```
  (\_/)
 ( •ᴗ• )
 c(")(")
```

**working**
```
  (\_/)
 ( ·.· )
 c(")(")
```

**thinking**
```
  (\_/)
 ( ◔_◔ )?
 c(")(")
```

**tired**
```
  (\_/)
 ( -.- )
 c(")(")  zzZ
```

**stressed**
```
  (\_/)
 ( O.O )!
 c(")(")
```

**celebrating**
```
  (\_/)
 ( ^ᴗ^ )♥
 c(")(")  ✨
```

**confused**
```
  (\_/)
 ( ó_ò )?
 c(")(")
```

**goodbye**
```
  (\_/)
 ( ´-` )
 c(")(")  바이
```

---

### kuma (bear)

**welcome**
```
   ___
  (◕ᴥ◕)
   ԅ ᴥ ᑕ
```

**working**
```
   ___
  (·ᴥ·)
   ԅ ᴥ ᑕ
```

**thinking**
```
   ___
  (◔ᴥ◔)…
   ԅ ᴥ ᑕ
```

**tired**
```
   ___
  (-ᴥ-)
   ԅ ᴥ ᑕ  zzZ
```

**stressed**
```
   ___
  (⊙ᴥ⊙)!
   ԅ ᴥ ᑕ
```

**celebrating**
```
   ___
  (^ᴥ^)
   ԅ ᴥ ᑕ  ✨
```

**confused**
```
   ___
  (⚆ᴥ⚆)?
   ԅ ᴥ ᑕ
```

**goodbye**
```
   ___
  (ᴗᴥᴗ)
   ԅ ᴥ ᑕ  또 봐
```

---

### bolt (robot)

**welcome**
```
  ┌─────┐
  │◉ ◡ ◉│
  └──┬──┘
   │ │ │
```

**working**
```
  ┌─────┐
  │· — ·│
  └──┬──┘
   │ │ │
```

**thinking**
```
  ┌─────┐
  │? ·· ?│
  └──┬──┘
   │ │ │
```

**tired**
```
  ┌─────┐
  │- ·· -│
  └──┬──┘
   │ │ │  low batt
```

**stressed**
```
  ┌─────┐
  │! >< !│
  └──┬──┘
   │ │ │  ⚠
```

**celebrating**
```
  ┌─────┐
  │★ ◡ ★│
  └──┬──┘
   │ │ │  BEEP ♪
```

**confused**
```
  ┌─────┐
  │? ⌒ ?│
  └──┬──┘
   │ │ │  err?
```

**goodbye**
```
  ┌─────┐
  │◡ ᴗ ◡│
  └──┬──┘
   │ │ │  off
```

---

### pip (penguin)

**welcome**
```
    .--.
   ( •ᴗ•)
   /|__|\
    d  b
```

**working**
```
    .--.
   ( ·.· )
   /|__|\
    d  b
```

**thinking**
```
    .--.
   ( ◔.◔ )
   /|__|\
    d  b  …
```

**tired**
```
    .--.
   ( -.- )
   /|__|\
    d  b  zzZ
```

**stressed**
```
    .--.
   ( O.O )
   /|__|\
    d  b  !
```

**celebrating**
```
    .--.
   ( ^▽^ )
   /|__|\
    d  b  ✨
```

**confused**
```
    .--.
   ( ?_? )
   /|__|\
    d  b
```

**goodbye**
```
    .--.
   ( u.u )
   /|__|\
    d  b  bye
```

---

### wisp (ghost)

**welcome**
```
   .─────.
  │ ◕  ◕ │
   ╲  ᵕ  ╱
    ˜˜˜˜˜
```

**working**
```
   .─────.
  │ ·  · │
   ╲     ╱
    ˜˜˜˜˜
```

**thinking**
```
   .─────.
  │ ◔  ◔ │
   ╲  ‿  ╱
    ˜˜˜˜˜  …
```

**tired**
```
   .─────.
  │ -  - │
   ╲     ╱
    ˜˜˜˜˜  zzZ
```

**stressed**
```
   .─────.
  │ ⊙  ⊙ │
   ╲  ○  ╱
    ˜˜˜˜˜  !
```

**celebrating**
```
   .─────.
  │ ^  ^ │
   ╲  ᵕ  ╱
    ˜˜˜˜˜  ✨
```

**confused**
```
   .─────.
  │ ?  ? │
   ╲  ·  ╱
    ˜˜˜˜˜
```

**goodbye**
```
   .─────.
  │ u  u │
   ╲  ᵕ  ╱
    . . .  fade
```

---

## Mood selection rules

Evaluate in order; first match wins:

| Priority | Condition | Mood |
|---------:|-----------|------|
| 1 | User just quit this sub-flow via `q` | `goodbye` |
| 2 | Last action produced an error OR input was unrecognized | `confused` |
| 3 | `exceeds_200k_tokens == true` (from statusline payload) | `stressed` |
| 4 | Just completed a successful apply / validation pass this turn | `celebrating` |
| 5 | `cost.total_duration_ms >= 5_400_000` (≥ 90 min) | `tired` |
| 6 | Currently generating a custom module | `thinking` |
| 7 | First main-menu render of the session | `welcome` |
| 8 | Default | `working` |

## Mood label translations

| Mood id | English | Korean | Japanese |
|---------|---------|--------|----------|
| welcome | ready | 준비됨 | 準備OK |
| working | on it | 작업 중 | 作業中 |
| thinking | thinking… | 생각 중… | 考え中… |
| tired | break? | 쉬어갈까? | 休憩？ |
| stressed | careful! | 조심해! | 注意! |
| celebrating | done ✨ | 완료 ✨ | 完了 ✨ |
| confused | hmm? | 음? | ん？ |
| goodbye | bye! | 또 봐! | またね! |

For languages not in the table, translate naturally (≤ 12 chars).

## Time-aware greetings (override `welcome` on main-menu render)

When the mood resolves to `welcome`, overlay a time-of-day flavor. Render the mascot with the `welcome` ASCII art but change the **label** to the flavor line below. Falls back to plain `welcome` label when outside these windows.

| Hour (local) | Flavor id | English | Korean |
|:---:|---|---|---|
| 05–07 | `dawn` | early bird | 일찍 왔네 |
| 08–10 | `morning` | good morning | 좋은 아침 |
| 11–13 | `noon` | lunch soon? | 점심 먹자 |
| 14–16 | `afternoon` | keep going | 집중 타임 |
| 17–19 | `evening` | wrapping up? | 마무리 중 |
| 20–22 | `night` | still at it? | 아직도? |
| 23–04 | `late` | night owl | 올빼미네 |

The LLM picks the flavor from the user's local time when rendering `welcome`. If the user's locale/timezone is unclear, default to using the shell's local time.

## Quip pool (random one-liners for events)

After specific events, print a short mascot-voiced line above or below the frame. Pick one at random per event so it doesn't feel scripted. Keep quips ≤ 50 chars, no dialogue tags like "Mew says:" — the mascot speaks via personality only.

### event: apply-bundle (after a bundle is successfully applied)

```
- Nice pick — that one's a crowd favorite.
- Bold call. Enjoy.
- Solid. Let's go.
- Locked in.
- That'll change the vibe.
- Excellent taste.
- Your terminal just got louder.
- Clean choice.
```

### event: toggle-module (when user toggles a module in mix)

```
- Good combo.
- Adding flavor.
- Interesting call.
- That pairs well.
- Taste is forming.
- OK, I see you.
- Bold addition.
- Hmm, that'll stand out.
```

### event: undo (after /mlk-kit:style undo)

```
- Walking it back? No judgement.
- Fresh start.
- Back to before.
- Reverted.
- One step back.
- Trying again? That's the game.
```

### event: reset (after /mlk-kit:style reset)

```
- Wiped clean.
- Blank slate.
- Back to stock.
- Nothing to see here.
- Starting over.
```

### event: rehatch (after re-rolling mascot)

```
- New friend incoming.
- Rolling the dice.
- Fresh face time.
- Who's next?
- Let's see who shows up.
```

### event: quit (on q / quit)

```
- See you around.
- Catch you later.
- Don't work too hard.
- Bye for now.
- Back anytime.
- Go get some air.
```

### event: preview (on preview-current-selection)

```
- Peeking, huh?
- Quick look.
- Snapshot time.
- Current state, coming up.
```

### event: first-apply (very first successful apply ever — tracked by stats.sh)

```
- Welcome to the club!
- First one — many to go.
- You're in.
- Congrats on the debut.
```

### event: late-night (when invoked between 23:00 and 04:59 local)

```
- Night shift, huh?
- Keeping me up?
- The owls are with you.
- Coffee nearby?
```

Stored at `${CLAUDE_PLUGIN_DATA}/last-quip.txt` so the same quip isn't shown two events in a row (command reads this, picks a new one not equal to the stored value).

## Achievements

Badges unlocked by `engine/stats.sh check-unlocks`. When one unlocks during an action, show a one-line toast above the next rendered frame:

```
🏆 Unlocked: Night Owl — working past midnight
```

| id | Label (EN) | Label (KO) | Trigger |
|----|-----------|-----------|---------|
| `first_apply` | First Apply | 첫 적용 | Apply any bundle, ever |
| `night_owl` | Night Owl | 올빼미 | Invoke /style between 23:00 and 04:59 |
| `early_bird` | Early Bird | 일찍 일어난 새 | Invoke /style between 05:00 and 06:59 |
| `collector` | Collector | 수집가 | Apply 3+ distinct bundles |
| `veteran` | Veteran | 베테랑 | 10+ total applies |
| `streakmaster` | Streak Master | 연속 출석 7일 | 7-day streak |
| `vibe_check` | Vibe Check | 감성 러버 | Apply the `vibrant` bundle |
| `minimalist` | Minimalist | 미니멀리스트 | Apply the `speedrun` bundle |

Add new achievements by (a) extending `engine/stats.sh` with the rule and (b) adding a row to this table.

## Assigned-mascot file format

Stored at `${CLAUDE_PLUGIN_DATA}/mascot.json`:

```json
{
  "id": "mochi",
  "name": "Mochi",
  "hatchedAt": "2026-04-17T05:23:01Z",
  "rollWeight": 45,
  "version": 1
}
```

Never mutate this file after hatching, except via the explicit `/mlk-kit:style rehatch` sub-command.
