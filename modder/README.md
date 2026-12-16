# Modding Dynamic Company Profile

Use the public API to award a company honour from your own mod's verified outcome. Use a core pull request to add a built-in honour. These recipes target Company Profile 0.13.1 with Modern Hooks 0.6.0 or newer and MSU 1.9.0 or newer.

## Build and try An Old Road Kept

From this directory, run `python -B build_example.py mod_company_honour_example.zip` with Python 3. Install the separate ZIP alongside Company Profile in `Battle Brothers/data`. The [preload](addon/mod/scripts/!mods_preload/mod_company_honour_example.nut) registers an honour that grants +2% scaled roster experience after one confirmed road duty. Its icon comes from the game.

Call `::CompanyHonourExample_OnRoadServiceCompleted()` after your add-on has confirmed and settled its outcome. The example has no encounter of its own. It checks Company API 1 and `company_honour_effects_v1`, obtains the current company context and sets cumulative progress to 1. Repeating the callback leaves one award. In a disposable campaign, check Honours, compare a normal scaled XP award with a fixed unscaled XP grant, then save and reload and check the recorded award and benefit again.

Supply both `XP` and `Barter` as bounded integers. Set the unused channel to zero. At least one channel must be nonzero. Built-in and optional honours share caps of +10% XP and one barter percentage point per company. Fixed unscaled XP uses the native grant. Keep provider IDs, goals and effect values stable across compatible releases. An absent provider or incompatible replacement leaves the historical award in the ledger and suspends the effect. Each definition can register once. `API.md` in the host source documents the complete contract and a separate descriptive-provider example.

## Add a built-in honour

Put each candidate row immediately after `local builtins = [` in `mod/dynamic_company_profile/honours.nut`. Use a stable ID, an available metric, a goal, player-facing wording and a tier. Specify an existing `ui/` PNG or ship a matching export as `ui/mods/dynamic_company_profile/honours/<id>.png` in `mod/gfx`.

This honour is recognition for twenty campaign wins.

```squirrel
{ID="twenty_victories", Name="Twenty Victories", Description="Win twenty campaign battles.",
    Metric="victories", Goal=20, Tier="Renowned", Icon="ui/icons/ambition.png", Effect=null},
```

This honour grants an existing XP benefit after an earned streak.

```squirrel
{ID="steady_company", Name="A Steady Company", Description="Win three campaign battles in a row.",
    Metric="best_streak", Goal=3, Tier="Notable", Icon="ui/icons/ambition.png",
    Effect={XP=2, Barter=0, Text="+2% company experience."}},
```

For an effect, include both integer channels and text for the honour tooltip. Earned bonuses contribute to the existing company caps. The Character pane shows the aggregate XP and barter totals and has three dedicated honour rows, for **A Proven Company**, **A Word Kept** and **A Month Under Arms**. Those mirrors must use a tracked counter or `days`. Keep existing IDs and thresholds stable. Review the existing limit of 19 saved awards, including campaigns that have used all provider slots.

The offline validator takes both blocks from this guide and exercises them in a temporary copy. It checks the third-win XP award and twentieth-win recognition, the original nine definitions, the Character mirrors and save validation. Follow the offline, browser and artwork checks in the host's `DEVELOPMENT.md` before submitting a PR.
