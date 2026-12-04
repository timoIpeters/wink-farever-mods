# Measuring gameplay stutters

Minimap, Item Utilities, and DPS Meter can be built with game-thread timing enabled. With Haxe 4.3.7 and the usual HLX runtime installed, run this from each mod directory:

```sh
haxe -D farever_perf compile.hxml
```

Use the generated implementation file with the matching mod. Ordinary builds omit these probes. To compare runs, use the same settings, character, and route; use a frame-time capture to confirm whether a timing spike coincides with an actual missed frame.

Search the HLX log for `[Farever perf]`. Each active measurement reports calls, units of work, total milliseconds, longest single call, and elapsed wall time. The first call after the 30-second window expires writes the summary. Idle gaps can make a window longer. The measurements overlap (e.g. damage recording can append to the journal); do not add all the totals together.

| Measurement | What counts as one unit | Suggested comparison |
| --- | --- | --- |
| HUD / main map sample | A marker remaining after discovery and filtering | Stand still, turn, then walk the same route with each map. |
| HUD / main map draw | A point handed to the renderer before viewport culling | Pan and zoom the main map; compare draw cost with sampling cost. |
| Reconcile locks | A backpack or equipment slot examined, occupied or empty | Compare no locks and a populated backpack with locks; repeat after changing equipment. |
| Local skill poll | A skill in the deduplicated roster | Compare the same fight with detailed recording on and off, keeping meter visibility the same. |
| Nonempty damage flush | One candidate visual compared with one damage packet | Compare single-target and multi-target encounters. Time includes final recording. |
| Journal append | An event appended | Compare low-activity periods and burst damage. |

For a long pause on exit or character change, the diagnostic DPS Meter also reports time spent waiting for the history lock separately from flushing pending writes. For a severe in-game freeze, enable More Settings → Performance diagnostics. Its existing report captures frames of 500 ms or longer, including native GPU resource recycling. These are different measurements; neither alone establishes which mod or driver caused a visible freeze.
