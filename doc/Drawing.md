# How the scene is drawn

The scene isn't painted on a canvas. `IsoMapElement` builds one Bloc child element per visible
piece: a polygon for each face, a pill for each badge. Bloc draws children in the order they
were added, so the whole trick is adding them in the right order, back to front (the painter's
algorithm).

## Each time `map:` is sent

`IsoMapElement>>map:` stores the map and calls `IsoMapElement>>rebuild`, which does four things.

### 1. Clear and size

`removeChildren`, `resetPicking`, `fitToMap`:

- It drops all old children and forgets the hover and selection.
- It places the projection's `origin` so the whole board fits. The top margin grows with the
  highest column (`maxHeight * levelHeight`), so tall towers aren't cut off.
- It sets the element's extent from the map size.

### 2. Cells and units, back to front

- `IsoMap>>cellsDo:` visits cells by increasing `x + y`, that is, row by row from the back of
  the screen to the front (see [Projection.md](Projection.md)).
- For each cell, `IsoMapElement>>addColumn:` adds three polygons: the left face, the right
  face, then the top diamond raised by `heightAt: * 14` px. It also remembers that top face in
  `topFaces` for the hover marker.
- Right after the cell, it draws the units whose front cell is that cell (`IsoMap>>entitiesAt:`).
  `IsoMapElement>>addEntity:` adds its sprite if it has one, upright and centered on its cells and
  scaled to its `height` (`addSpriteOf:`). Otherwise `addBoxOf:` adds three polygons, left face, right face and roof, standing on
  the highest cell under the unit.
- Anything added later covers what came before. So a column in front hides the columns behind
  it, and a unit hides the cells behind it but is itself hidden by columns in front of it.

### 3. Badges last

- `IsoMapElement>>addBadgeFor:` adds a dark rounded pill with a `BlTextElement`, placed above
  each unit and outlined with its `badgeColor`.
- They're added after everything else, so labels are never covered. `badgeCount` remembers how
  many there are.

### 4. Every polygon goes through one helper

`IsoMapElement>>polygonElement:` turns a list of screen points into a `BlElement`. It computes
their bounding box, positions the element at its top-left corner, and gives it a
`BlPolygonGeometry` with the points relative to that corner. `IsoMapElement>>addPolygon:color:`
fills it.

## Afterwards, without a rebuild

- **Hover**: `IsoMapElement>>hoverCell:` inserts a translucent yellow diamond right after that
  cell's top face. Units and columns in front still cover it.
- **Selection**: `IsoMapElement>>selectEntity:` inserts a white outline just below the badges.
- **Reach**: selecting a unit inserts a light tint right after the top face of each cell it can
  reach.
- **Movement**: a walking unit's faces are moved in the children order and slid on screen;
  nothing else is redrawn (see [Movement.md](Movement.md)).
- **Zoom and pan**: `IsoMapView` only moves and scales the whole element. Nothing is redrawn
  piece by piece.

Here's how the children are ordered for one cell with a unit:

```
… earlier cells …
cell (2,3): left face, right face, top face, [hover marker if hovered]
unit standing in front at (2,3): left face, right face, roof
… later cells and units …
[selection outline]
badges
```

## Trade-offs

- **The order is everything.** It's correct for units with one-cell footprints, like the
  arena's. A big unit is drawn only after its front cell, so it can wrongly cover, or be covered
  by, tall columns beside it.
- **Cost.** It's 3 elements per cell plus 3 per unit. That's fine for the 14×14 arena, about
  600 elements. Big maps would want the terrain flattened into one cached element.
- **Changes need a rebuild.** Changing heights, terrain or badges means sending `map:` again,
  which redraws everything.

See [Picking.md](Picking.md) for how the mouse finds the cell or unit under it.
