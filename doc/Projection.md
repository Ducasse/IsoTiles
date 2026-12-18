# The isometric projection

`IsoProjection` turns grid cells of an `IsoMap` into diamonds on screen.
The whole projection comes down to one rule: moving along x shifts a tile right and down,
moving along y shifts it left and down, so the square grid turns into a diamond.

```
        grid (model)                         screen (IsoMapElement)

     x →                                              origin
   y +-----+-----+-----+                                 /\
   ↓ | 0,0 | 1,0 | 2,0 |                           y ↙  /0,0\  ↘ x
     +-----+-----+-----+                               /\    /\
     | 0,1 | 1,1 | 2,1 |                              /0,1\  /1,0\
     +-----+-----+-----+                             /\    \/    /\
     | 0,2 | 1,2 | 2,2 |                            /0,2\  /1,1\  /2,0\
     +-----+-----+-----+                            \    /\    /\    /
                                                     \/1,2\  /2,1\/
                                                      \    /\    /
                                                       \/2,2\  /
                                                        \    \/
                                                         \  /
                                                          \/
```

## The formula

`IsoProjection>>gridToScreen:` maps a grid point to the screen, with tiles of
`tileWidth` × `tileHeight` pixels (64 × 32 by default):

```
screen = origin + (((x - y) * tileWidth / 2) @ ((x + y) * tileHeight / 2))
```

For example, cell `2 @ 1` has its top corner at `origin + ((2 - 1) * 32) @ ((2 + 1) * 16) = origin + (32 @ 48)`.

## How to read it

- **`x - y` sets the horizontal position.** Cells with the same `x - y` lie on one vertical
  line on screen, like `1 @ 0` and `2 @ 1`. Each step is half a tile width, 32 px.
- **`x + y` sets the vertical position, and therefore the depth.** Cells with the same `x + y`
  sit on the same screen row. Each step is half a tile height, 16 px. That's why
  `IsoMap>>cellsDo:` walks cells by increasing `x + y`: that order goes from back to front,
  which is the painter's order.
- **A cell is a diamond.** `IsoProjection>>cornersOfCell:` projects the cell's four grid corners:
  `x @ y` at the top, `(x + 1) @ y` on the right, `(x + 1) @ (y + 1)` at the bottom and
  `x @ (y + 1)` on the left.
- **The 2:1 ratio** (64 × 32) makes the diamond edges slope at about 26.6°, the classic
  pixel-art isometric angle.
- **Going back** (`IsoProjection>>screenToGrid:`) reverses the two sums. It turns the pixel
  offsets back into `x - y` and `x + y`, then solves for x and y. That's how a mouse click
  will find a cell when picking is added.

## What comes on top of the projection

- **Height** is a plain vertical offset: a column with h levels is raised by `h * 14` px
  (`IsoMapElement>>lift:`). It isn't part of the grid math.
- **Zoom** in `IsoMapView` scales the result afterwards, without changing the projection.

## Try it

```smalltalk
(IsoProjection new cornersOfCell: 2 @ 1).
IsoProjection exampleCorners.
IsoMapView exampleArena.
```
