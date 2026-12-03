# December 3 Item Utilities compatibility review

Scope: Item Utilities only. Compared the supplied December client with the
November 3 baseline. The game bytecode was inspected locally and is not
included in this repository.

| Input | SHA-256 | Bytecode |
| --- | --- | --- |
| November 3 baseline | `5133f32393ca94ba401e0396fc067eff5a6d2a63e16b66c5bf8658c75ab8fa3c` | 6 |
| December 3 client | `f197d9e1d203694a9cb5f5a2b5272982832608e77541807e6f8ae6396971a986` | 7 |

## Required changes

- `st.Loadout.canSetAppearance` now takes an additional optional `Ref<Bool>`
  argument. `st.Loadout.setAppearance` takes the same new argument before its
  completion callback. Both mod calls now supply null, matching native
  `GearAppearance.equip` and retaining normal slot, aptitude and collection
  checks. Previously, validation had the wrong argument count and applying a
  slot supplied the callback in the optional flag's position.
- `TalentView.init` now nests the root talent group in a `root-list` navigation
  flow, alongside neighboring tree choices. The old direct-child search could
  not find it, leaving the preset controls without a required layout anchor.
  Use the game's new `branchRoot` field after initialization, retaining the
  previous lookup as a fallback for the older UI.

## Other reviewed contracts

- All 47 annotated hook declarations and seven manually registered inspect
  hook declarations retain their native argument and return types.
- Checked 174 literal native member/constructor references, including calls
  using the specialization type constant. None were missing. Apart from the
  two appearance calls above, changed rich signatures concern nested native
  item/skill definition fields rather than call argument counts.
- No removed class field used by the source's literal field names was found.
  Game arrays, inventory objects and replicated state continue to be read
  through their native APIs rather than copied into mod-module layouts.
- Inventory transfer, drop, sort, equip and sell entry points retain their
  contracts. Quick-loot's surrounding controller update, interaction and
  target-selection flow remains compatible; the input update adds native
  target-lock handling before the mod's postfix runs.
- Inspect's player context-menu construction and UnitScene constructor are
  unchanged. Tooltip initialization's cast changes do not require a mod change.
- Skill/arsenal RPC contracts remain compatible. The game adds bulk talent
  APIs but retains `setTalentRank`; its normal validation now also rejects
  changes during combat and checks talent feature availability. Presets still
  use the validated RPC and stop on a rejected acknowledgement.
- The December bytecode uses version 7. HLX Core 0.0.14 includes the live-module
  recovery/reflection fix for that format.

## Validation

- Full interpreter suite: 21 suites, 4,637 checks passed.
- New appearance boundary test enforces both December call signatures, checks
  hidden/default appearances and permission rejection, and verifies delayed
  success/failure callbacks. It passes under both the interpreter and HashLink.
  Reverting either corrected native call independently makes it fail.
- Cross-module appearance and skill/arsenal serialization tests pass on the
  pinned CI HashLink runtime, as do the existing arsenal and bank-affinity
  native tests.
- Production implementation and dependency bootstrap compile with Haxe 4.3.7
  and the current HLX runtime.

This is bytecode, build and automated-test validation, not an in-game test.
Test applying appearance presets (including hidden/default slots), talent
preset controls while switching trees, equipment/arsenal presets, item locking,
bank transfers and Inspect in the December client. No release or maximum-game-
version metadata is changed here.
