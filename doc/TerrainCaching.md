# Terrain caching for big maps (future work)

This note describes a possible performance improvement for big maps. It is not implemented yet.

## The problem

Today every visible piece is its own Bloc element: 3 per cell (two side faces and a top) plus
3 per unit, plus badges (see [Drawing.md](Drawing.md)).

| Map | Elements |
|---|---|
| 14×14 arena | ~600 |
| 50×50 | ~7,500 |
| 100×100 | ~30,000 |

Bloc goes through all of them for layout and drawing, and walks them to dispatch events. At a
few thousand elements that's fine. At tens of thousands, panning and zooming get sluggish, and
`IsoMapElement>>map:` takes noticeably long to rebuild.

Yet almost none of those elements change. The terrain is static; only units, badges and markers
move.

## The idea

Draw the terrain once into a single element and keep only what changes as live elements:

```
before:  [face][face][top][face][face][top] … ×30,000 … [unit faces] [badges]
after:   [terrain: one element, drawn once]  [unit faces] [markers] [badges]
```

There are three ways to build that one element:

1. **A custom element with its own drawing method.** It draws all the column polygons in one
   pass on Bloc's canvas. It stays sharp at any zoom, and it's the cleanest approach.
2. **A pre-rendered image.** Render the terrain once to a `Form` (`asForm`, as the README
   picture is made) and show it. It's the simplest and fastest to draw, but it blurs when zoomed
   in and uses memory on big maps.
3. **Bloc's own caching or compositing support**, if the Bloc version offers it for a subtree.
   Check what Pharo 15's Bloc provides before picking 1 or 2.

## The catch: heights break the simple version

Right now units are interleaved with the cells. A unit is drawn right after its front cell, so
a tall column in front of it covers it. If all the terrain becomes one layer drawn first, every
unit lands on top of every column. A unit standing behind the tower would show through it.

So caching has to keep the depth order. The options:

- **Cache only what can't overlap units.** Flat ground goes into the cache. Columns taller than
  a unit's base stay live elements, in order. This fits maps that are mostly flat.
- **Cache per row.** One cached element per `x + y` row, with units inserted between rows.
  That's about 2× the map's width in elements instead of 3× its area. For 100×100, that's 200
  row elements instead of 30,000.
- **Draw units into the cache too, in order,** and redraw the cache only when a unit moves.
  It's simple, but movement becomes expensive.

Per-row caching is the best general answer: it keeps the drawing order exact and cuts the
element count by about 100×.

## What stays the same

- **Picking** is already geometric. `IsoMapElement>>cellAt:` and `IsoMapElement>>entityAt:`
  work on the cell and unit outlines, not on Bloc elements, so they don't care how the terrain
  is drawn (see [Picking.md](Picking.md)). `cellAt:` would want a faster index on big maps:
  compute the candidate cells from `IsoProjection>>screenToGrid:` instead of testing all of
  them.
- **Hover marker**: it's inserted after its cell's top face today. With row caching, it would
  go after its row.
- **Zoom and pan** are unchanged, since `IsoMapView` transforms the whole element anyway.

## When it's worth doing

Not yet for the arena; 600 elements are no problem. It becomes worth it once maps get around
40×40 or bigger. Before changing anything, measure: time `map:` and a pan on a 100×100 map with
the profiler, so the gain can be confirmed afterwards.
