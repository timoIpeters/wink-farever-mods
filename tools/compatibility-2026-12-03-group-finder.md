# December 3 Group Finder compatibility review

Scope: Group Finder only. Compared the supplied December client with the
November 3 baseline. The game bytecode was inspected locally and is not
included in this repository.

| Input | SHA-256 | Bytecode |
| --- | --- | --- |
| November 3 baseline | `5133f32393ca94ba401e0396fc067eff5a6d2a63e16b66c5bf8658c75ab8fa3c` | 6 |
| December 3 client | `f197d9e1d203694a9cb5f5a2b5272982832608e77541807e6f8ae6396971a986` | 7 |

## Required change

The new `GameApp.finishedLoading` first checks the loading screen's minimum
display duration. It can return without setting the final loading state or
calling `onLoadingEnd`, and the update loop can call it again while waiting.
Group Finder's postfix previously treated every return as the end of travel,
clearing its transfer guard and forcing another party capture.

Move that postfix to `GameApp.onLoadingEnd`. Its `(GameApp) -> Void` contract
and body are unchanged, and `finishedLoading` calls it only after setting the
final loading state. This keeps the saved party/listing identity protected
through the loading-screen delay and avoids repeated forced party captures.

## Other reviewed contracts

- All 14 hook declarations retain compatible argument/return representations.
  `connectTo`'s connection-info object renames `token` to `playerToken` and gains
  an instance token. Group Finder accepts it as Dynamic and does not read or
  modify it. The replacement `onLoadingEnd` hook was checked in both clients.
- Checked 108 native member/constructor references. No missing members or
  changed call signatures were found. No removed class field used by the
  source's literal field names was found.
- Replicated party members, leader lookup, player/account IDs, class/level
  metadata and ignore-list access retain their contracts. Native invitation
  eligibility still uses a maximum of four party members.
- `Whispers.sendMessage__impl` and `sendInviteGroup__impl` are unchanged,
  including cross-zone delivery. Changes to their public RPC wrappers concern
  generated code and logging, not the mod's arguments or callbacks.
- Incoming invitation notifications no longer carry a preformatted `desc`, but
  retain `PlayerGroupInvited`, the leader name, sender and target fields used by
  Group Finder. `NetNotify.select` and the chat channel/message enum shapes are
  unchanged, preserving rejection/reapplication matching and request packets.
- Local chat receipt, chat-row initialization and native player-text cleaning
  are unchanged. The existing notification timestamps, orange styling and
  profanity filtering still use those paths.
- Window/frame APIs and text-input interception retain their contracts. Badge
  texture APIs retain theirs too; the new texture streaming path requires a
  mip chain, so the embedded PNG badges are not eligible for mip streaming.
- Heartbeat scheduling, the shared busy setting and Fareverly credentials do
  not depend on the changed game interfaces.
- The December bytecode uses version 7. HLX Core 0.0.14 includes the live-module
  recovery/reflection fix for that format.

## Validation

- Group Finder's full suite: 12 suites, 729 checks passed, including instance
  travel, listing identity, invitation replies, requests, badges and UI.
- Shared Fareverly presence suite: 30 checks passed.
- Production implementation and dependency bootstrap compile with Haxe 4.3.7
  and the current HLX runtime.

This is bytecode, build and automated-test validation, not an in-game test.
Test keeping a listing open through dungeon/rift entry, requesting a group,
accepting or declining the native invitation, and reapplying after declining.
No release or maximum-game-version metadata is changed here.
