# Picking: cell and entity silhouettes

`IsoMapElement>>silhouetteOfCell:` answers the outline a cell's column covers on screen,
as a list of six screen points. Picking uses it to decide whether the mouse is over that
column, whichever face the mouse is on.

## The silhouette of a cell

A cell is drawn as a column: a diamond top raised by its height, plus two side faces going
down to the ground. Together they cover a six-sided shape:

```
            1 top
           /    \
   6 left       2 right        <- top face, raised by heightAt: * 14 px
         |  \  /  |
         |   \/   |            <- left face | right face
   5 left    |    3 right      <- ground corners
          \  |  /
           4 bottom            <- ground bottom corner
```

The six points come in clockwise order:

1. top corner of the raised top face
2. right corner of the raised top face
3. right corner on the ground
4. bottom corner on the ground
5. left corner on the ground
6. left corner of the raised top face

It takes points 1, 2 and 6 from `IsoMapElement>>topOfCell:` (the cell's diamond, lifted by
`IsoMapElement>>lift:`), and points 3, 4 and 5 from `IsoProjection>>cornersOfCell:` (the same
diamond on the ground). The top face's bottom corner isn't needed, because it lies inside the
outline.

On a flat map, the column is 14 px high (height 1), so the shape is just the diamond with a
thin strip below it.

## How picking uses it

- `IsoMapElement>>cellAt:` walks all cells back to front and tests each outline with
  `IsoMapElement>>polygon:includes:`. That method checks the point is on the inner side of all
  six edges, which works because the shape is convex. The last cell that contains the point is
  the one in front, so a tall column hides the cells behind it.
- `IsoMapElement>>silhouetteOfEntity:` does the same for a unit. With a sprite it is the
  sprite's whole rectangle, transparent corners included; otherwise it is the unit's box, using its footprint,
  the height of the cell it stands on, and its own height. `IsoMapElement>>entityAt:` tests
  entities from front to back and answers the first hit.

Mouse positions reach these methods through `BlMouseEvent>>localPosition`, which undoes the
element's transformation, so picking stays right when `IsoMapView` zooms and pans the map.

See [Projection.md](Projection.md) for how grid points become screen points.
