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
- **Walking** (`walk:along:`) puts the unit on the next cell of the path, redraws, and schedules
  the next step with a `BlDelayedTaskAction` after `stepDuration` (150 ms by default; zero moves
  at once). At the end the unit stays selected and shows its new reach.
- Clicks are ignored while a unit walks (`isMoving`).

## Limits

- **One-cell units.** The search walks the unit's `position` only, so a unit with a bigger
  footprint could be moved partly onto water or onto another unit.
- **A full redraw per step.** Each step rebuilds the whole scene (`redrawKeepingSelection`),
  which keeps the drawing order right as the unit passes in front of or behind columns. That is
  a few milliseconds on the arena but about 350 ms per step on a 100×100 map.
- **No turns or rules.** Any unit can move any number of times; there are no teams, turns,
  attacks or terrain costs yet.
