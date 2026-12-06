# Learnings

My own notes on what this project taught me about building software with AI agents: decisions, insights and evidence I can point to in a conversation or an interview. Agents don't edit this file unless I ask. (`DEVLOG.md` is the session-by-session log.)

## Talking points

The short versions, one line each, newest first. Each links to an entry below.

- Headless checks passed, the real Mac still broke: an agent needs a human on real hardware in the loop. → [2026-12-05 · Testing where the user is](#2026-12-05--testing-where-the-user-is)
- One input abstraction pays for 2-player, replay tests and a future bot. → [2026-12-05 · Design for the tests you want](#2026-12-05--design-for-the-tests-you-want)
- Cut scope on day one: an editor, a bot and a twist don't fit in 60–90 hours. → [2026-12-05 · Scope before code](#2026-12-05--scope-before-code)

## Agent scorecard

What I delegated, how it went, what I had to change. Useful for "how do you actually work with AI tools?"

| Date | Task | Delegated? | Outcome | What I changed or caught |
| --- | --- | --- | --- | --- |
| 2026-12-05 | Design doc | Drafted by agent from my answers | Good first draft | Named player 2 (Baby Bear); every design call was mine |
| 2026-12-05 | Architecture | Proposed by agent | Accepted with my choices | Picked Godot collision, GUT, per-character tuning, loose rules |
| 2026-12-05 | Movement, test room, tuning panel, 29 tests, CI | Fully | Worked first run; CI green | — |
| 2026-12-05 | Window and UI scaling on Mac | Fully | Took 3 rounds | Found by playing: embedded game window, panel too big, then too small on Retina |

## Entries

Template:

```
### YYYY-MM-DD · Short title
**Context:** what I was doing.
**Insight:** what I learned, in one or two sentences.
**Evidence:** commit, test, screenshot or link.
```

### 2026-12-05 · Stack and Architecture Choice
**Context:** Starting a new kind to me type of project with AI
**Insight:** TBH, I only had a cursory look at the stack that Claude suggested. I gave it my requirements: good for game dev, cross-platform, and it came back with 2 or 3 suggestions and a recommendation. So my research into this was fairly minimal and I trusted Claude to give me the top choices and the main properties of each. I went with the Claude's recommended option. I did NOT become an expert on it, and I may not ever, if the project goes smoothly. Of course, if it doesn't and I have to go look under the hood a lot, I may become more knowledgeable. We'll see what happens, that's kind of the point of this experiment.
**Evidence:** The entire project so far.

### 2026-12-05 · Testing where the user is

**Context:** The agent verified everything headless on Linux, including screenshots, before pushing. On my Mac, the game was tiny (Godot 4.7 embeds it in the editor), then the tuning panel was huge, then tiny on Retina.
**Insight:** _(your words)_ Automated checks covered logic, not my environment. Three quick rounds of me playing and sending screenshots fixed what no test would have caught.
**Evidence:** commits `299bfe5`, `5cf3ce2`, `83ef1a6`, `307166d`.
**How I'd say it:** A pretty sweet testing setup. Claude's idea. I didn't have to ask.

### 2026-12-05 · Design for the tests you want

**Context:** Choosing the architecture before writing code.
**Insight:** _(your words)_ Players never read the keyboard; each gets one input frame per tick from a swappable source. That one rule makes player 2 a second instance, makes replay tests a recorded file, and leaves room for a bot.
**Evidence:** `docs/architecture.md`, `game/input/`, `tests/integration/test_test_room.gd`.
**How I'd say it:** It was just a vibe check for me, as I had never worked on games. But it made intuitive sense as an engineer. I went with the Claude's suggestion. For extra points, I could ask for alternatives and compare them and choose the best one, but I'm not trying to learn a ton about game dev specifically, more about the agentic AI development process.

### 2026-12-05 · Scope before code

**Context:** Initial plan had a level editor, a beatability bot, replay tests, 2-player and a twist in 6–8 weeks of mornings.
**Insight:** _(your words)_ I shelved the editor and the bot on day one and kept the replay tests, the cheapest piece with the best story.
**Evidence:** `docs/design.md`, "Out of scope".
**How I'd say it:** A pretty trivial early-project convo with Claude about the scope. I wanted a project for 4-8 weeks, very part-time. I think what we landed on is more than realistic.
