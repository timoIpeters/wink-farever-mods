# December 3 Trade and Marketplace compatibility

Compared Farever 0.3.1.32082 with 0.4.0.34420, using the supplied November
and December game bytecode. No Marketplace runtime change was identified.

- All 36 hook declarations still resolve with the same signatures. Of 206
  statically identified native member references, 198 have identical signatures.
  The other eight (`HInfusion.canBeInfused`, five `HItem` helpers, `HText.item`
  and `ui.Tooltip.fromItem`) retain their call arguments and return
  representations. Nested item metadata changed, but Marketplace does not
  read the removed `mount` or `moveSpeedMultiplier` properties.
- The native player interaction menu, party invitations, and whisper paths
  used to open trades and deliver requests remain available. Trade membership
  checks read the party roster. The mod does not depend on the loading
  callback that changed for Group Finder.
- Inventory slot dragging, the drop request and pickup eligibility paths,
  and the item-link chat draft, message and tooltip interfaces remain
  compatible. Flawless and Prismatic retain their original flag positions
  (0 and 1 respectively). Listings and presence continue to use Fareverly.

Validation: production implementation and bootstrap compile; the interpreter
suite passes 2,086 checks. HashLink tests exercise the trade controller, item links, listings, UI and
presence. These are fixture tests. On the December client, check the social
menu with another player, complete a trade, link an item in chat, and open a
listing after entering a dungeon. No release metadata was changed.
