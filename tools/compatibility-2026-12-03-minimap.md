# December 3 Minimap compatibility review

Scope: Minimap only. Compared the supplied December client with the November 3
baseline. The game bytecode was inspected locally and is not included here.

| Input | SHA-256 | Bytecode |
| --- | --- | --- |
| November 3 baseline | `5133f32393ca94ba401e0396fc067eff5a6d2a63e16b66c5bf8658c75ab8fa3c` | 6 |
| December 3 client | `f197d9e1d203694a9cb5f5a2b5272982832608e77541807e6f8ae6396971a986` | 7 |

## Required change

`ent.Hero.isSameGroup` changed from `(Hero, Hero) -> Null<Bool>` to
`(Hero, Hero, Ref<Bool>) -> Bool`, including the receiver. The new optional
argument defaults to false; enabling it also treats players in the same
non-overworld instance as grouped. Minimap needs ordinary party membership.

`PlayerMarkers.isPartyMember` now supplies a null reference for that optional
argument. The old argument count could throw during marker collection, which
clears the collected markers and delays the next refresh. The player-marker
test and main-map test boundary now enforce the December signature and Boolean
return. The updated regression rejects the previous implementation.

## Other reviewed changes

- All 16 Minimap hook declarations retain their argument and return types.
- Native region and unit/element data gained fields. Minimap passes those native
  objects through reflection and reads their fields by name; it does not copy
  their physical layouts. No removed field used by Minimap was identified.
- The native NPC progress implementation avoids an intermediate goal array,
  and quest icons are now cached. Minimap already delegates progress and icon
  selection to those APIs.
- The world chest completion/reset path is unchanged, as are the existing chest,
  station and rift element IDs. Rift selection and its event initialization are
  unchanged. Existing chest families and activity-reward exclusions remain.
- Map panning, zoom hooks and coordinate conversions retain their contracts.
  Native activity-marker creation gained a region argument, but Minimap does
  not call that method directly.
- The new image texture-streaming implementation retains the `Loading` flag at
  bit 9. Native `Image.toTile` disables streaming and ensures full-resolution
  pixels when necessary. No required Minimap tile API change was identified.
- HashLink bytecode v7 needs a compatible loader. HLX Core 0.0.14 includes the
  live-module recovery/reflection fix for the new layout.

## Validation

- Full Minimap interpreter suite: 27 suites, 6,995 checks.
- Production implementation and dependency bootstrap compile with Haxe 4.3.7.
- Native HashLink numeric conversion and the main-map integration suites pass,
  together with the updated player-marker regression.

This is bytecode, build and automated-test validation, not an in-game test.
Check nearby players, party joins/leaves, party arrows and markers on both maps
in the December client. This change does not publish a release or alter the
existing release's maximum game version.
