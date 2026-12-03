# December 3 More Settings compatibility review

Compared the supplied November client (0.3.1.32082, HashLink bytecode 6) and
December client (0.4.0.34420, bytecode 7). Checked all 184 registered hooks
across 122 distinct December methods, including argument counts and primitive
representations. No version or release metadata was changed.

## Graphics

- The old PSO cache no longer exists. The DX12 driver now passes a runtime
  shader, input count and callback bound to the compiled shader into
  `PipelineConfigCache.resolveConfig`. Keep one-variant replay in quiet frames:
  verify the callback's receiver, input count and shader identity, copy the
  cache's dynamic-state mask, and pass the original callback to the native
  decoder. Unrecognized callbacks, loading and background compilation still
  run natively. All existing contention, shader replacement and reset guards
  remain in place.
- Time cache writes on the new cache, the render pass at `Renderer.upscale`,
  and DLSS frame-generation state/mode changes on the DX12 DLSS backend.
  The backend's frame count and force flag are now values, not references.
- Verified that the driver's frame buffer allocator reset still precedes
  draining `frame.toRelease` with `dx12.resource_release`. The terrain
  composition and remote character weapon/gear/body-part ordering used by the
  other optimizations are still present.

## Combat and chat

- Damage and healing displays now receive `DamageInfo`. Its skill is an ID,
  not a skill object. Resolve game skill art from that ID or its definition's
  native reference. Attach the icon beside the counter; the native display
  no longer has an `iconBmp` field. Unknown skills with no art show just the
  number. Fancy colours use the display's native affinity and critical flag.
- The incoming damage feed now receives a Float. For healing, compare the
  feed's last row before and after the native call; a missing source/target or
  a heal too small to display can't apply its art or style to a prior row.
- For bomblet travel, read the effect definition from the new skill step's
  `inf`. Block effects now receive a blocker string. Live hit effects still
  receive skill objects; keep those separate from combat number notifications.
- The same-map coordinate request used by `/box` was removed. The command
  reports that it is unavailable without sending a movement request. The
  other chat commands and social interaction bindings are unchanged.

## Validation

Production implementation and bootstrap build with Haxe 4.3.7. The interpreter
and HashLink suites exercise combat UI, performance, input, social features and
GPU cleanup. Native-facing tests also check bound callback identity, pipeline
handle returns and concurrent resource release. Game rendering, real device
transitions and multiplayer were not run here.

In the client, test skill icons and fancy numbers on a critical hit and an
incoming heal, enter a busy area with performance improvements on, and try the
None/Max bomblet presets on the same fight.
