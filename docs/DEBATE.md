# Personality panel debate (2026-12-14)

Five reviewers with different personalities read the first draft of the plan
(README, GDD, TECH_ARCHITECTURE, ROADMAP, CHARACTERS, RESEARCH) and argued with it.
Their verdicts, where they agreed, where they split, and what changed.

## The panel
| Seat | Lens | One-line verdict |
|---|---|---|
| ENTP (Debater) | Contrarian | "16 km² is the wrong unit. Cans per 100 m is what makes a route fun. Network the truck from its first commit." |
| ISTJ (Logistician) | Discipline | "No limit, no dates, no numbers. Add a written go/no-go gate before M4 and freeze Early Access scope." |
| ESFP (Entertainer) | Is it fun? | "The plan playtests the spreadsheet, not the party. Pull the jokes into the vertical slice." |
| INTJ (Architect) | Strategy | "Sequencing is backwards: commodity parts first, differentiators and highest tech risk last." |
| ISTP (Builder) | What breaks | "The step rider breaks first. Riders shouldn't have physics, and a GDScript heightfield at 0.25 m won't run." |

## What they all agreed on (5/5)
- Keep "stop and playtest with real friends after the vertical slice". Everyone
  called it the most important line in the roadmap.
- "Weight you can feel" can't be proven by unit tests. It needs a human feel check.
- The crew on one truck (driver + step riders) is the real hook, more than the city
  size or the landfill.

## Strong majority (3-4 of 5)
- **Co-op too late** (ENTP, ISTP, INTJ, ISTJ): build networked from the start; the
  bag-into-hopper handoff across three authorities will double-count or lose bags.
- **City pipeline too early** (ENTP, ESFP, INTJ): a hand-made dense 1 km² beats a
  huge sparse OSM suburb. Defer `tools/citygen`.
- **Bad network test** (ISTJ, ISTP, INTJ): "within 0.5 m" fails with a 100 ms
  buffer at speed (about 1.4 m at 50 km/h), and loopback proves little about real lag.

## Split decisions
- **Landfill heightfield.** INTJ: pull it into the slice as a risk spike. ENTP:
  "Dirt Works will always beat us at dirt", so it shouldn't be the identity.
  **Resolution:** a timeboxed spike in the slice (prove it runs), and it stays a
  side activity, not the headline feature.
- **The Colonel's gray officer coat.** ENTP and INTJ: even without flags, an 1860s
  gray coat reads one specific way and adds rating/streamer risk. ESFP: the bit is
  the fun. **Eric decided (2026-12-14): full Confederate look**, kept to this character's
  cosmetics so it can be swapped later if a store or rating board requires it.

## What changed in the plan
1. **New M0.5 netcode spike** (ISTP): cube truck, one rider, one bag, 150 ms fake lag.
2. **Riders on the step have no physics** (ISTP): they attach to a seat slot and
   get physics back when they step off.
3. **Server confirms "bag in hopper"** (ISTP, ISTJ): one authority applies the
   mass change; clients only predict the visual.
4. **Network check redefined** (ISTJ): compare positions at the same timestamp
   after extrapolation, and also run over a real internet link.
5. **Networked from M1** (ENTP): co-op merged into M1/M2 instead of a later M3.
6. **Physics tick 120 Hz; M1.1 split** (ISTP): springs + simple grip + brakes first.
7. **Human feel gate in M1** (INTJ, ENTP).
8. **Party layer in the slice** (ESFP): one public-domain song, the Colonel's ping,
   a few Dot/Sal lines, horn, falling off the step, bursting bags, one random street
   event per shift.
9. **Gray-box dump cycle + heightfield spike in the slice** (INTJ): integer heights,
   0.5 m cells, dirty-tile updates, C++ allowed (ISTP).
10. **Vertical Slice Gate with numbers** (ISTJ): see ROADMAP.md.
11. **Early Access scope frozen** (ISTJ, ENTP): rear loader, front loader, landfill
    dozer, hand-made map up to 4 km². Citygen becomes a post-gate stretch, with a
    "snap to nearest road" fallback for missing address data (ISTP).
