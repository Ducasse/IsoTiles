"
I am a Bloc element that draws an `IsoMap` in isometric projection: each cell as a column (two side faces and a coloured top raised by its height), the entities as extruded boxes standing on the cells, and a badge above each entity that has one.

## Examples

```
IsoMapElement exampleArena
```

## Design Rationale

- Every face and badge is a child `BlElement` with a polygon geometry. Children are added in painter's order (cell columns back to front, each followed by the entities standing in front of it, badges last) so no explicit z-index is needed and badges always stay on top.
- Building children rather than drawing on a canvas keeps the code independent from the Bloc canvas backend and makes each piece pickable later.
- Terrain colors come from `IsoMapElement class>>terrainColors`; an unknown kind is drawn magenta so it shows up.

## Usage

1. Client code creates me and sends `map:`, which rebuilds all my children.
2. After changing the map (terrain, heights or badges), send `map:` again to redraw.

## Implementation Notes

- The child count grows with the number of cells (3 per cell plus 3 per entity); fine for a few thousand cells. Large maps should draw the terrain into one cached element.
"
Class {
	#name : 'IsoMapElement',
	#superclass : 'BlElement',
	#instVars : [
		'map',
		'projection',
		'levelHeight'
	],
	#category : 'IsoTiles',
	#package : 'IsoTiles'
}

{ #category : 'examples' }
IsoMapElement class >> exampleArena [
	"A tactics battle arena: raised platforms, coloured special panels, units with HP badges."

	<example>
	^ self instanceArena asForm asMorph openInWindowLabeled: 'Iso arena'
]

{ #category : 'instances' }
IsoMapElement class >> instanceArena [

	<sampleInstance>
	^ self new
		  map: IsoMap instanceArena;
		  yourself
]

{ #category : 'colors' }
IsoMapElement class >> terrainColors [
	"Answer the base color of each terrain kind."

	^ Dictionary newFrom: {
		  (#grass -> (Color r: 0.42 g: 0.6 b: 0.35)).
		  (#stone -> (Color r: 0.62 g: 0.6 b: 0.56)).
		  (#water -> (Color r: 0.25 g: 0.45 b: 0.7)).
		  (#road -> (Color r: 0.15 g: 0.15 b: 0.16)).
		  (#redPanel -> (Color r: 0.85 g: 0.25 b: 0.3)).
		  (#bluePanel -> (Color r: 0.3 g: 0.5 b: 0.95)).
		  (#yellowPanel -> (Color r: 0.95 g: 0.8 b: 0.25)) }
]

{ #category : 'building' }
IsoMapElement >> addBadgeFor: anEntity [
	"Add a dark pill above anEntity showing its badge text, outlined with its badge color."

	| badge top width |
	width := anEntity badgeText size * 7 + 20.
	badge := BlElement new
		         geometry: (BlRoundedRectangleGeometry cornerRadius: 10);
		         background: (Color r: 0.07 g: 0.07 b: 0.09);
		         border: (BlBorder paint: anEntity badgeColor width: 2);
		         extent: width @ 22;
		         yourself.
	badge addChild: ((BlTextElement new text: (anEntity badgeText asRopedText
		   foreground: Color white;
		   fontSize: 12;
		   yourself))
			 position: 10 @ 3;
			 yourself).
	top := (projection gridToScreen: anEntity position + (anEntity footprint / 2)) + (self lift: (map baseHeightOf: anEntity)).
	badge position: top - (width / 2 @ (anEntity height + 30)).
	self addChild: badge
]

{ #category : 'building' }
IsoMapElement >> addColumn: aCell [
	"Add a cell as a column: its left and right side faces down to the ground, then its top diamond."

	| corners up color |
	corners := projection cornersOfCell: aCell.
	up := self lift: (map heightAt: aCell).
	color := self colorOfTerrain: (map at: aCell) at: aCell.
	self
		addPolygon: {
			((corners at: 4) + up).
			((corners at: 3) + up).
			(corners at: 3).
			(corners at: 4) }
		color: (Color r: 0.45 g: 0.36 b: 0.28).
	self
		addPolygon: {
			((corners at: 3) + up).
			((corners at: 2) + up).
			(corners at: 2).
			(corners at: 3) }
		color: (Color r: 0.33 g: 0.26 b: 0.2).
	self addPolygon: (corners collect: [ :p | p + up ]) color: color
]

{ #category : 'building' }
IsoMapElement >> addEntityBox: anEntity [
	"Add an entity as an extruded box standing on its cells: left face, right face and roof."

	| p f base up left front right back |
	p := anEntity position.
	f := anEntity footprint.
	base := self lift: (map baseHeightOf: anEntity).
	up := 0 @ anEntity height negated.
	back := (projection gridToScreen: p) + base.
	right := (projection gridToScreen: p + (f x @ 0)) + base.
	front := (projection gridToScreen: p + f) + base.
	left := (projection gridToScreen: p + (0 @ f y)) + base.
	self
		addPolygon: {
			left.
			front.
			(front + up).
			(left + up) }
		color: (anEntity color adjustBrightness: -0.15).
	self
		addPolygon: {
			front.
			right.
			(right + up).
			(front + up) }
		color: (anEntity color adjustBrightness: -0.3).
	self
		addPolygon: {
			(back + up).
			(right + up).
			(front + up).
			(left + up) }
		color: anEntity color
]

{ #category : 'building' }
IsoMapElement >> addPolygon: points color: aColor [
	"Add a child filling the polygon of screen points with aColor."

	| topLeft |
	topLeft := points inject: points first into: [ :m :p | m min: p ].
	self addChild: (BlElement new
		 geometry: (BlPolygonGeometry vertices: (points collect: [ :p | p - topLeft ]));
		 background: aColor;
		 position: topLeft;
		 extent: (points inject: points first into: [ :m :p | m max: p ]) - topLeft;
		 yourself)
]

{ #category : 'colors' }
IsoMapElement >> colorOfTerrain: aSymbol at: aCell [
	"Answer the fill color of a terrain kind, slightly checkered so cells stay readable."

	| base |
	base := self class terrainColors at: aSymbol ifAbsent: [ Color magenta ].
	^ (aCell x + aCell y) even
		  ifTrue: [ base ]
		  ifFalse: [ base adjustBrightness: 0.03 ]
]

{ #category : 'initialization' }
IsoMapElement >> initialize [

	super initialize.
	projection := IsoProjection new.
	levelHeight := 14.
	self background: (Color r: 0.16 g: 0.17 b: 0.22)
]

{ #category : 'converting' }
IsoMapElement >> lift: aLevel [
	"Answer the screen offset of a height in levels."

	^ 0 @ (aLevel * levelHeight) negated
]

{ #category : 'accessing' }
IsoMapElement >> map [

	^ map
]

{ #category : 'accessing' }
IsoMapElement >> map: anIsoMap [
	"Set the map and rebuild all children from it."

	map := anIsoMap.
	self rebuild
]

{ #category : 'accessing' }
IsoMapElement >> projection [

	^ projection
]

{ #category : 'building' }
IsoMapElement >> rebuild [
	"Recreate my children in painter's order: each cell column back to front, the entities standing in front of it right after it, and all badges last."

	| w h span maxLevel |
	self removeChildren.
	w := projection tileWidth.
	h := projection tileHeight.
	span := map extent x + map extent y.
	maxLevel := map maxHeight.
	projection origin: map extent y * (w / 2) + 20 @ (maxLevel * levelHeight + 70).
	self extent: span * (w / 2) + 40 @ (span * (h / 2) + (maxLevel * levelHeight) + 100).
	map cellsDo: [ :cell |
		self addColumn: cell.
		(map entitiesAt: cell) do: [ :each | self addEntityBox: each ] ].
	map entitiesInDrawOrder do: [ :each | each hasBadge ifTrue: [ self addBadgeFor: each ] ]
]
