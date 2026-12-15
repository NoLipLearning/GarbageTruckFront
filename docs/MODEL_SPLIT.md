# Who builds what: Claude Code (Opus 5.5) vs Codex (GPT-6.3 Astra)

Researched 2026-12-15. Sources: [CNBC launch story](https://www.cnbc.com/2026/12/11/openai-announces-gpt-6point3-astra-its-latest-ai-model.html),
[DataCamp](https://www.datacamp.com/blog/gpt-6-3-astra),
[MarkTechPost](https://www.marktechpost.com/2026/12/12/openai-gpt-6-3-astra-release/),
[TestingCatalog](https://www.testingcatalog.com/openai-launches-gpt-6-3-astra-with-persistent-mode/),
[TechEBlog](https://www.techeblog.com/openai-gpt-6-3-astra-release-features-cost/).

## What GPT-6.3 Astra is
OpenAI's flagship, released 2026-12-11, available in ChatGPT and Codex (paid plans)
and in the API as `gpt-6.3-astra`. 1.05M-token context, $8 / $40 per million tokens.

## What the sources say it's good at (mostly OpenAI's own numbers)
- **Long autonomous runs.** "Persistent mode" (Codex and Responses API only) works up
  to 24 hours on one task. Sources flag it can burn many tokens, so set a spending cap.
- **Websites and games from one prompt.** Reviewers preferred its sites over the
  previous model's in nearly 4 of 5 of 855 prompts.
- **Video, audio, image input**, and 3D/Blender examples (rebuilding scenes in Blender).
- **Cheap and fast for its class**, roughly 25% faster than GPT-6.2 Astra, and far
  cheaper per terminal-benchmark task than Claude's biggest model.
- Terminal-Bench 4.1: 67.3% vs 65.8% for both Opus 5.5 and Fable 5.2 (OpenAI's table).

## Where the sources say Claude is as good or better
- Fable 5.2 slightly leads Astra on the Artificial Analysis Intelligence Index
  (about 65 vs 64) and FrontierCode.
- No source claims Astra beats Claude at multiplayer netcode, vehicle physics or
  custom simulation. Nothing was benchmarked there either way.
- Caveat: most figures are OpenAI-reported; Astra's predecessor was criticised for
  stopping early. Astra is also noted as more likely to act beyond what you asked.

## The split (my judgment, based on the above plus risk)
The rule: **Claude Code owns what is hard to get right and hard to test by eye.
Astra owns what is content-heavy, long-running or judged by looking at it.**

| Work | Owner | Why |
|---|---|---|
| M0.5 netcode spike, authority model, `Net` autoload | **Claude Code** | Subtle races (bag counted twice); needs careful reasoning |
| M1 vehicle physics, hydraulics, mass/COM | **Claude Code** | Core "weight you can feel" risk |
| M3 landfill heightfield + replication | **Claude Code** | Highest technical risk, may need C++ |
| Slice Gate measurements, DECISIONS.md, code review of Astra's PRs | **Claude Code** | Independent check |
| Blender scripts for every `.glb` in ASSET_SPEC.md | **Astra** | 3D/Blender strength, cheap, parallel |
| Gray-box street + 20 service points (M2.4), prop placement | **Astra** | Content generation, long task |
| UI: menus, lobby screen, dispatcher UI, score screen (M2/M5) | **Astra** | Website-like, visual |
| Party layer content: street events data, voice-line text, emote anims (M2.5) | **Astra** | Content volume |
| Old Town hand-built map (M4) from the modular kit | **Astra** (Persistent mode) | Big, repetitive, visual |
| Audio sourcing list, credits screen, store page copy | **Astra** | Writing and assembly |

## Ground rules so they don't collide
1. **Separate folders.** Claude: `game/autoload/ vehicles/ pickup/ sites/ spike/` and
   `game/tests/`. Astra: `game/assets/ ui/ world/` , `game/data/streets/ events/`,
   `tools/blender/`. Anything shared (project.godot, ROADMAP.md, DECISIONS.md) is
   edited only in small, separate PRs.
2. **One branch and PR per task**, named `claude/...` or `astra/...`.
3. **Contracts are the handshake**: `game/data/asset_contracts.json` and
   `docs/ASSET_SPEC.md`. If a model is wrong, fix the model, never the code.
4. **Every PR must pass `scripts/test.sh`** locally and in CI before it's marked ready.
5. **Astra stays in scope.** Do exactly the task; don't refactor Claude's folders.
6. **Cap spending** on Persistent mode runs.
7. `AGENTS.md` (read by Codex) points at `CLAUDE.md`, so both follow the same rules.
