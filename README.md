# IsoTiles

A small isometric tile rendering system for [Pharo](https://pharo.org), built on
[Bloc](https://github.com/pharo-graphics/Bloc).

![A tactics battle arena rendered with IsoTiles](doc/arena.png)

IsoTiles draws a tile map in isometric projection: cells with terrain kinds and heights,
entities standing on them as sprites (or extruded boxes when they have none), and a badge (text
and color) above each entity.
The view pans by dragging and zooms with the mouse wheel around the pointer. Moving the mouse
highlights the cell under it, and clicking selects a unit; picking takes tile heights, zoom and
pan into account. A selected unit shows the cells it can reach (within its move range, not
across water, and climbing at most its jump in height); clicking one walks the unit there.

## Loading

```smalltalk
Metacello new
	baseline: 'IsoTiles';
	repository: 'github://Ducasse/IsoTiles:master/src';
	load
```

This loads Bloc `v3.2.0` as a dependency. Groups: `Core` (the code only), `Tests`, and
`default` (both).

## Trying it

```smalltalk
"The arena in a Bloc space: drag to pan, mouse wheel to zoom,
 click a unit to see where it can go, click a lit cell to move it."
IsoMapView exampleArena.

"The same map as a static picture."
IsoMapElement exampleArena.
```

Here the space is zoomed in on the alien team, with the Knight selected and the cells it can
reach lit:

![The alien team in the Bloc space, with the Knight selected](doc/alien-space.png)

## Building a map

```smalltalk
| map view |
map := IsoMap new extent: 8 @ 8.
map fill: (0 @ 3 corner: 7 @ 3) with: #water.
map raise: (5 @ 5 corner: 6 @ 6) to: 3.
map addEntity: (IsoEntity new
		 name: 'Knight';
		 position: 2 @ 5;
		 height: 44;
		 color: Color blue;
		 sprite: IsoSprites alien;
		 badgeText: 'Knight  HP 48';
		 moveRange: 3;
		 jump: 1;
		 yourself).
view := IsoMapView new map: map; yourself.
view openInSpace
```

A sprite is any `Form`, scaled to the entity's `height`; leave `sprite:` out to get a box in the
entity's color.

Terrain kinds and their colors are listed in `IsoMapElement class>>terrainColors`.

To react to clicks on units:

```smalltalk
view mapElement whenSelectionChangedDo: [ :entity |
	entity ifNotNil: [ entity name traceCr ] ]
```

## Main classes

| Class | Role |
|---|---|
| `IsoProjection` | Converts grid coordinates to screen coordinates and back |
| `IsoMap` | The model: terrain kinds, cell heights and entities |
| `IsoEntity` | A unit, building or prop, with a footprint, a height and a badge |
| `IsoSprites` | The sprites shipped with the project: `alien`, `gem` and `mine` |
| `IsoMapElement` | The Bloc element that draws a map in painter's order |
| `IsoMapView` | A viewport that pans and zooms an `IsoMapElement` |

How the projection works is explained in [doc/Projection.md](doc/Projection.md).

## Credits

The sprites come from [Kenney](https://kenney.nl)'s
[Starter Kit Match-3](https://github.com/KenneyNL/Starter-Kit-Match-3), licensed
[CC0](https://creativecommons.org/publicdomain/zero/1.0/).
