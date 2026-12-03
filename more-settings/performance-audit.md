# Performance improvements: December 3 client review

Compared the November client with Farever 0.4.0.34420. None of the five active optimizations is fully duplicated by the December client. This is a comparison of code paths, not a frame-time benchmark.

| Mod behavior | Evidence in the December client |
| --- | --- |
| Reuse terrain textures while their inputs are unchanged | Both `world.terrain.Terrain.emit` and `updateGlobals` have the same instruction sequences as in November. The former calls the latter on each emit; the latter still composes terrain textures and binds the globals. Changes to chunk loading and iteration do not replace this cache. |
| Spread DX12 pipeline warm-up across quiet frames | `DX12Driver.doCompileShader` passes the shader, input count and build callback to `PipelineConfigCache.resolveConfig`. It still loops over cached variants and calls the builder inline for eligible ones. Native caching avoids some builds; it does not schedule this replay across frames. |
| Move queued DX12 resource releases off the frame thread | `DX12Driver.beginFrame` changed, but still resets the frame's buffer allocator, then drains `frame.toRelease` in a loop calling `dx12.resource_release`. The mod targets that queue, not the separate placed-texture free list. |
| Stage initial cosmetic loading for remote heroes | `UnitView.displaySkin` still calls `updateDynamicVisuals`. The latter still runs weapon, gear, body-part, and blend-shape updates in sequence. The native worker budget cannot interrupt one large job; the mod splits eligible remote character builds into smaller jobs. |
| Trim stale numeric combat-feed rows | `EffectsFeed.addLine` still appends to `activeLines` and spaces queued messages by 0.15 seconds. There is no native equivalent to the mod trimming damage/heal rows at 32 while preserving other notifications. |

The generic worker-queue optimization is **already retired**: in both clients, `lib.Workers.work` runs main-thread jobs against a time budget and removes the completed batch. More Settings only measures this method for optional diagnostics. The damage-number, bee, and Bomblet limits are independent display settings.

To assess the remaining optimizations' value on a particular machine, compare frame times with the setting on and off in the same busy scene; the bytecode alone cannot establish the size of a performance gain.
