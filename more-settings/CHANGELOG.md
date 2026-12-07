# Changelog

## Unreleased

- Added **Mouse camera smoothing** and **Mouse camera smoothing speed** under General. Turning smoothing off makes the camera turn exactly with the mouse, as it already does for aiming skills. Gamepad play and aiming skills keep the native behavior. Defaults keep the game's smoothing.
- Added comma thousands separators to boss HP numbers, e.g. `123,456 (100%)`.
- Added **Show boss health** under General (off by default), displaying current boss HP before the native percentage and retaining shield information. Supports live toggling and both clients.
- Renamed More Audio Settings to More Settings across source, configuration display name, build output, workflow, artifact, and release ZIP.
- Imported previous More Audio Settings/Mute Unfocused preferences without deleting backups.
- Added Disable profanity filter, retaining HTML escaping and the standalone saved preference when available.
- Added fast-travel volume, coordinated with unfocused volume and in-game master-volume changes.
- Added location-specific ally attack, buff, and model visibility controls. All default off.
- Kept local-player, enemy, ability timing, and gameplay/network behavior intact.
- Added regression coverage and a CI test gate.

## v1.0.0 - 2026-08-25

- Initial working release.
- Mutes Farever's internal `vca:/MASTER` when the game loses focus.
- Restores the previous master VCA volume when focus returns.
- Uses an HLX postfix hook on `GameApp.update`.
