# AGENTS.md — Defender IV (working title)

Rules for every AI coding agent (Codex, Gemini, Claude, etc.) working on this repo. Read this file fully before doing anything.

## Project in one paragraph
A 2D landscape **castle-defense** game inspired by Defender II/III (Droidhen). The castle is on the left, enemies walk in from the right, and the player touches/holds on the battlefield to aim and auto-fire straight-line arrows. Between waves the player buys upgrades. Hand-drawn 2D fantasy art. Targets are **Windows → Android → iOS (last)**. It is a learning/portfolio project, so there is **no monetization, no ads, no IAP and no analytics SDKs**.

The owner is a computer-engineering graduate who **does not write code**. Agents do all implementation. Explain results in plain **Turkish** when reporting to the owner. In-game UI strings start in **Turkish** (English localization later). Code, comments and identifiers are in English.

## Source of truth
| Doc | Purpose |
|---|---|
| `docs/GDD.md` | Game design (v2, "Sade Kale, Sonsuz Sefer"): what the game is |
| `docs/UX_FLOW.md` | Every screen: content, buttons, tap rules |
| `docs/LEVEL_DESIGN.md` | Endless stage engine + how to author encounters/content packs |
| `docs/CORE_SYSTEM.md` | Battle math contract (damage, armor, elements, battle end lock) |
| `docs/TECH.md` | Architecture, folder layout, data formats, coding conventions |
| `docs/ROADMAP.md` | Ordered task list with acceptance criteria. **Work top-down; tick boxes when done.** Current phase: **Phase R**. |
| `docs/ART_STYLE.md` | Visual style guide for AI-generated assets |

**Simplicity rule (GDD v2):** only 2 currencies (gold, gems), one shop screen, no chests/materials/evolution/loot boxes. Do not re-add these or any new currency, screen or tab without owner approval.

If you change a design decision, update the relevant doc in the same commit.

## Tech stack (fixed — do not change without owner approval)
- **Godot 4.4+ stable**, **GDScript** with static typing. No C#, no GDExtension unless unavoidable.
- Renderer: **Mobile**. Base resolution 1920×1080, stretch `canvas_items` / `keep`.
- Godot project root: `game/` (open `game/project.godot`).
- Game content (enemies, waves, upgrades, skills) lives in **JSON under `game/data/`**, never hard-coded.

## Hard rules
1. **Legal / IP:** `reverse-engineering/` contains the original APKs and the REA tool. Use it **for inspiration only**. NEVER copy art, audio, text, names, code or exact numeric tables from the APKs into `game/`. Mechanics are fine; assets and data are not. Write all numbers from scratch in our own balance.
2. `reverse-engineering/` is git-ignored. Never commit it or move files out of it into `game/`.
3. Small, testable steps: one ROADMAP task per commit. Message format: `feat(T1.2): drag-to-aim bow` (Phase R: `feat(R3.1): ...`, content packs: `feat(C1): ...`).
4. Every task must leave the project **runnable** (no parse errors). Verify headless if Godot is on PATH:
   `godot --headless --path game --quit` (must exit with no script errors).
5. Use placeholder shapes (ColorRect/Polygon2D) until Phase 3 (art). Don't block gameplay on art.
6. Don't add plugins/addons without listing them in `docs/TECH.md`.
7. Touch-first input: every action must work with a single finger. Mouse is emulated as touch.
8. Keep scripts < ~300 lines; split by responsibility.
9. **Art Prompting Standard:** Every art/design brief handed to Codex or any image-generation pipeline MUST be written in detailed, technical English (perspective, exact pixel geometry/symmetry, lighting/material lock, explicit negative constraints, and a `1280×720` composite review gate — see `docs/ART_STYLE.md`). Never send short/vague Turkish art prompts.

## Done = 
Code runs, ROADMAP checkbox ticked, docs updated if needed, committed. Give a short Turkish summary to the owner of what they can now try.
