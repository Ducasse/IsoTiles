"
I convert between grid coordinates of an isometric map and screen coordinates.

A grid cell (x, y) is drawn as a diamond whose top corner is at `origin + ((x - y) * tileWidth / 2) @ ((x + y) * tileHeight / 2)`. `gridToScreen:` and `screenToGrid:` are exact inverses, so the same projection draws the map and picks a cell under the mouse.

## Examples

```
IsoProjection exampleCorners
```

## Design Rationale

- The projection is a separate object so the model (`IsoMap`, `IsoEntity`) stays in grid units and knows nothing about pixels.
- A 2:1 tile (width twice the height) is the classic pixel-art isometric ratio; other ratios work as well.

## Usage

1. `IsoMapElement` creates me in its `initialize` and keeps me.
2. It sends me `gridToScreen:` for every corner it draws.

I am mutable through my setters but meant to be configured once.
"
Class {
	#name : 'IsoProjection',
	#superclass : 'Object',
	#instVars : [
		'tileWidth',
		'tileHeight',
		'origin'
	],
	#category : 'IsoTiles',
	#package : 'IsoTiles'
}

{ #category : 'examples' }
IsoProjection class >> exampleCorners [
	"The screen corners of the cell (2, 1) with a 64x32 tile, shown in an inspector."

	<example>
	^ (self instanceDefault cornersOfCell: 2 @ 1) inspect
]

{ #category : 'instances' }
IsoProjection class >> instanceDefault [

	<sampleInstance>
	^ self new
		  origin: 200 @ 20;
		  yourself
]

{ #category : 'converting' }
IsoProjection >> cornersOfCell: aGridPoint [
	"Answer the four screen corners (top, right, bottom, left) of the cell at aGridPoint."

	^ {
		  (self gridToScreen: aGridPoint).
		  (self gridToScreen: aGridPoint + (1 @ 0)).
		  (self gridToScreen: aGridPoint + (1 @ 1)).
		  (self gridToScreen: aGridPoint + (0 @ 1)) }
]

{ #category : 'converting' }
IsoProjection >> gridToScreen: aGridPoint [
	"Answer the screen point of a grid point; integer grid points are the top corners of cells."

	| sx sy |
	sx := aGridPoint x - aGridPoint y * (tileWidth / 2).
	sy := aGridPoint x + aGridPoint y * (tileHeight / 2).
	^ origin + (sx @ sy)
]

{ #category : 'initialization' }
IsoProjection >> initialize [

	super initialize.
	tileWidth := 64.
	tileHeight := 32.
	origin := 0 @ 0
]

{ #category : 'accessing' }
IsoProjection >> origin [

	^ origin
]

{ #category : 'accessing' }
IsoProjection >> origin: aPoint [

	origin := aPoint
]

{ #category : 'converting' }
IsoProjection >> screenToGrid: aScreenPoint [
	"Answer the grid point (possibly fractional) drawn at a screen point. Truncate it to get the cell."

	| p a b |
	p := aScreenPoint - origin.
	a := p x / (tileWidth / 2).
	b := p y / (tileHeight / 2).
	^ a + b / 2 @ (b - a / 2)
]

{ #category : 'accessing' }
IsoProjection >> tileHeight [

	^ tileHeight
]

{ #category : 'accessing' }
IsoProjection >> tileHeight: aNumber [

	tileHeight := aNumber
]

{ #category : 'accessing' }
IsoProjection >> tileWidth [

	^ tileWidth
]

{ #category : 'accessing' }
IsoProjection >> tileWidth: aNumber [

	tileWidth := aNumber
]
