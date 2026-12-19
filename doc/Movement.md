# Unit movement

Selecting a unit shows the cells it can reach. Clicking one of them walks the unit there along
the shortest path, one cell at a time.

## Where a unit can go

`IsoMap>>pathsFor:` answers a dictionary from each reachable cell to the shortest path there.
It is a breadth-first search from the unit's position over the four neighbours of each cell
(`IsoMap>>neighboursOf:`). A step from one cell to the next is allowed when
(`IsoMap>>canStep:from:to:`):

- the next cell is walkable: inside the map and not water (`IsoMap>>isWalkable:`);
- no other unit stands there (`IsoMap>>entityOccupying:`);
- the height difference is at most the unit's `jump` (1 by default), going up or down.

The search stops after `moveRange` steps (4 by default). Breadth-first visits cells in order of
distance, so the first time it reaches a cell is along a shortest path. It records one parent
link per cell, and `IsoMap>>pathTo:parents:` follows those links back to build each path.
`IsoMap>>reachableCellsFor:` is the same set of cells, without the unit's own cell.

## What the view does

In `IsoMapElement`:

- **Selecting** a unit (`selectEntity:`, or a click on it) draws its outline and tints the top
  face of every reachable cell (`showReachOf:`). Each tint is inserted right after its cell's
  top face, like the hover marker, so units and columns in front still cover it
  (see [Drawing.md](Drawing.md)).
- **Clicking** goes through `clickAt:`: a click on a unit selects it; a click on a reachable cell
  moves the selected unit there (`moveSelectedEntityTo:`); anywhere else clears the selection.
- **Walking** (`walk:along:`) slides the unit from cell to cell along the path, one cell every
  `stepDuration` (150 ms by default; zero moves at once). At the end the unit stays selected and
  shows its new reach.
- Clicks are ignored while a unit walks (`isMoving`).

## Sliding without redrawing

A step doesn't rebuild the scene. `IsoMapElement` remembers, for each unit, the elements of its
sprite (or three box faces) and of its badge (`entityPieces`, `entityBadges`), and for each cell its first piece
(`firstPieces`, in drawing order `cellSequence`). `slide:to:then:` then:

1. moves the unit's faces in the drawing order, just after everything drawn for the front one
   of the two cells (`place:after:`, `slotAfterCell:`), so the unit is never hidden by the cell
   it is walking onto or from;
2. animates the faces, the badge and the selection outline by the screen offset between the two
   cells, height included (`screenOffsetFrom:to:`), with a `BlNumberTransition`;
3. at the end, sets the unit's position and moves its faces just after the destination cell,
   which is where a rebuild would put them.

The terrain is never touched, so a step costs about 40 ms on a 100×100 map instead of a 450 ms
rebuild. A test checks that the scene after a walk is pixel-identical to a fresh rebuild.

## Limits

- **One-cell units.** The search walks the unit's `position` only, so a unit with a bigger
  footprint could be moved partly onto water or onto another unit.
- **Badges keep their order.** A badge stays where it was among the other badges, so when two
  units' badges overlap after a move, the one in front may be drawn below the other until the
  next rebuild.
- **No turns or rules.** Any unit can move any number of times; there are no teams, turns,
  attacks or terrain costs yet.
