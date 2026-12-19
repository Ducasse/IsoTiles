"
I represent an isometric tile map: a grid of cells, each with a terrain kind (`#grass`, `#stone`, `#water`, `#redPanel`, …) and a height in levels, plus the `IsoEntity` objects standing on it.

I am a pure model in grid units: `IsoMapElement` turns me into Bloc elements through an `IsoProjection`.

## Examples

```
IsoMap exampleArena
```

## Design Rationale

- Terrain and heights are stored as dictionaries from grid point to value, defaulting to `#grass` and level 1, so a map is described by a few `fill:with:` and `raise:to:` calls rather than full matrices.
- `entitiesAt:` indexes entities by their front cell, so a renderer can draw each entity right after the cell column in front of which it stands, which keeps the painter's order right on uneven ground.
- `baseHeightOf:` puts an entity on the highest cell under its footprint.
- `pathsFor:` answers where a unit can move with a breadth-first search over the four neighbours of each cell: a step needs a walkable cell (not water), not taken by another entity, within the unit's `jump` in height, and at most `moveRange` steps in all. Breadth-first gives the shortest path to every reachable cell in one pass, which is what both the reach display and the move need.

## Usage

1. A class-side builder (`instanceArena`) or client code creates me with `extent:`, then shapes me with `fill:with:`, `at:put:`, `raise:to:` and `heightAt:put:`.
2. Entities are added with `addEntity:`.
3. `IsoMapElement>>map:` reads me and draws me.

## Invariants and Assumptions

- Entity footprints are expected not to overlap; overlapping boxes may be drawn in the wrong order.
- Movement assumes one-cell units: `pathsFor:` walks the unit's `position` only, so a larger footprint can be moved partly onto water or other units.
"
Class {
	#name : 'IsoMap',
	#superclass : 'Object',
	#instVars : [
		'extent',
		'terrain',
		'entities',
		'heights'
	],
	#category : 'IsoTiles',
	#package : 'IsoTiles'
}

{ #category : 'examples' }
IsoMap class >> exampleArena [
	"The arena map model in an inspector."

	<example>
	^ self instanceArena inspect
]

{ #category : 'instances' }
IsoMap class >> instanceArena [
	"A tactics battle arena: a raised stone platform with steps, a high tower, a river, coloured special panels, a team of aliens against a team of mines, and a gem to win."

	<sampleInstance>
	| map alien mine |
	map := self new extent: 14 @ 14.
	map fill: (0 @ 6 corner: 13 @ 7) with: #water.
	map raise: (0 @ 6 corner: 13 @ 7) to: 0.
	map fill: (6 @ 6 corner: 7 @ 7) with: #stone.
	map raise: (6 @ 6 corner: 7 @ 7) to: 1.
	map fill: (8 @ 8 corner: 11 @ 11) with: #stone.
	map raise: (8 @ 8 corner: 11 @ 11) to: 3.
	map raise: (7 @ 8 corner: 7 @ 11) to: 2.
	map fill: (7 @ 8 corner: 7 @ 11) with: #stone.
	map fill: (1 @ 1 corner: 2 @ 2) with: #stone.
	map raise: (1 @ 1 corner: 2 @ 2) to: 6.
	map raise: (3 @ 1 corner: 3 @ 2) to: 4.
	map raise: (4 @ 1 corner: 4 @ 2) to: 2.
	map fill: (9 @ 1 corner: 11 @ 3) with: #redPanel.
	map fill: (2 @ 9 corner: 4 @ 11) with: #bluePanel.
	map fill: (9 @ 9 corner: 10 @ 10) with: #yellowPanel.
	alien := IsoSprites alien.
	mine := IsoSprites mine.
	{
		#( 'Knight  HP 48' 3 10 #( 0.25 0.45 0.95 ) ).
		#( 'Mage  HP 30' 5 12 #( 0.35 0.55 1.0 ) ).
		#( 'Archer  HP 35' 9 9 #( 0.3 0.5 0.9 ) ).
		#( 'Golem  HP 90' 10 2 #( 0.9 0.3 0.3 ) ).
		#( 'Imp  HP 22' 12 4 #( 0.85 0.35 0.4 ) ).
		#( 'Sniper  HP 28' 1 1 #( 0.8 0.25 0.3 ) ) } do: [ :row |
			map addEntity: (IsoEntity new
				 name: (row first copyUpTo: $ );
				 badgeText: row first;
				 position: (row at: 2) @ (row at: 3);
				 height: 44;
				 sprite: ((row at: 4) last > 0.5
					  ifTrue: [ alien ]
					  ifFalse: [ mine ]);
				 color: (Color r: (row at: 4) first g: ((row at: 4) at: 2) b: (row at: 4) last);
				 yourself) ].
	map addEntity: (IsoEntity new
		 name: 'Gem';
		 position: 11 @ 8;
		 height: 32;
		 moveRange: 0;
		 sprite: IsoSprites gem;
		 yourself).
	^ map
]

{ #category : 'adding' }
IsoMap >> addEntity: anEntity [

	entities add: anEntity.
	^ anEntity
]

{ #category : 'accessing' }
IsoMap >> at: aGridPoint [
	"Answer the terrain kind of a cell, #grass when none was set."

	^ terrain at: aGridPoint ifAbsent: [ #grass ]
]

{ #category : 'accessing' }
IsoMap >> at: aGridPoint put: aSymbol [

	(self includesCell: aGridPoint) ifFalse: [ ^ SubscriptOutOfBounds signalFor: aGridPoint ].
	^ terrain at: aGridPoint put: aSymbol
]

{ #category : 'accessing' }
IsoMap >> baseHeightOf: anEntity [
	"Answer the level an entity stands on: the highest cell under its footprint."

	| level |
	level := 0.
	self cellsIn: (anEntity position corner: anEntity frontCell) do: [ :cell | level := level max: (self heightAt: cell) ].
	^ level
]

{ #category : 'movement' }
IsoMap >> canStep: anEntity from: aCell to: anotherCell [
	"Answer whether anEntity can walk from aCell to the adjacent anotherCell: walkable, free, and within its jump."

	| occupant |
	(self isWalkable: anotherCell) ifFalse: [ ^ false ].
	occupant := self entityOccupying: anotherCell.
	(occupant isNil or: [ occupant == anEntity ]) ifFalse: [ ^ false ].
	^ ((self heightAt: anotherCell) - (self heightAt: aCell)) abs <= anEntity jump
]

{ #category : 'enumerating' }
IsoMap >> cellsDo: aBlock [
	"Evaluate aBlock with each cell point, back to front."

	0 to: extent x + extent y - 2 do: [ :sum |
		0 to: extent x - 1 do: [ :x |
			| y |
			y := sum - x.
			(y between: 0 and: extent y - 1) ifTrue: [ aBlock value: x @ y ] ] ]
]

{ #category : 'enumerating' }
IsoMap >> cellsIn: aRectangle do: aBlock [
	"Evaluate aBlock with each cell from aRectangle origin to aRectangle corner, both included, clipped to the map."

	(aRectangle origin x max: 0) to: (aRectangle corner x min: extent x - 1) do: [ :x |
	(aRectangle origin y max: 0) to: (aRectangle corner y min: extent y - 1) do: [ :y | aBlock value: x @ y ] ]
]

{ #category : 'accessing' }
IsoMap >> entities [

	^ entities
]

{ #category : 'accessing' }
IsoMap >> entitiesAt: aGridPoint [
	"Answer the entities whose front cell is aGridPoint: they are drawn right after that cell."

	^ entities select: [ :each | each frontCell = aGridPoint ]
]

{ #category : 'accessing' }
IsoMap >> entitiesByFrontCell [
	"Answer a dictionary from cell to the entities whose front cell it is. Renderers build it once per redraw instead of asking entitiesAt: for every cell."

	^ entities groupedBy: [ :each | each frontCell ]
]

{ #category : 'accessing' }
IsoMap >> entitiesInDrawOrder [
	"Answer my entities back to front, the order a painter draws them."

	^ entities asArray sort: [ :a :b | a depth <= b depth ]
]

{ #category : 'movement' }
IsoMap >> entityOccupying: aCell [
	"Answer the entity whose footprint covers aCell, or nil."

	^ entities detect: [ :each | each occupies: aCell ] ifNone: [ nil ]
]

{ #category : 'accessing' }
IsoMap >> extent [

	^ extent
]

{ #category : 'accessing' }
IsoMap >> extent: aPoint [

	extent := aPoint
]

{ #category : 'accessing' }
IsoMap >> fill: aRectangle with: aSymbol [
	"Set the terrain kind of every cell from aRectangle origin to aRectangle corner, both included, clipped to the map."

	self cellsIn: aRectangle do: [ :cell | self at: cell put: aSymbol ]
]

{ #category : 'accessing' }
IsoMap >> heightAt: aGridPoint [
	"Answer the height of a cell in levels, 1 when none was set."

	^ heights at: aGridPoint ifAbsent: [ 1 ]
]

{ #category : 'accessing' }
IsoMap >> heightAt: aGridPoint put: anInteger [

	(self includesCell: aGridPoint) ifFalse: [ ^ SubscriptOutOfBounds signalFor: aGridPoint ].
	^ heights at: aGridPoint put: anInteger
]

{ #category : 'testing' }
IsoMap >> includesCell: aGridPoint [

	^ (aGridPoint x between: 0 and: extent x - 1) and: [ aGridPoint y between: 0 and: extent y - 1 ]
]

{ #category : 'initialization' }
IsoMap >> initialize [

	super initialize.
	extent := 10 @ 10.
	terrain := Dictionary new.
	heights := Dictionary new.
	entities := OrderedCollection new
]

{ #category : 'movement' }
IsoMap >> isWalkable: aCell [
	"Answer whether a unit can stand on aCell: inside the map and not water."

	^ (self includesCell: aCell) and: [ (self at: aCell) ~= #water ]
]

{ #category : 'accessing' }
IsoMap >> maxHeight [
	"Answer the height of the highest cell, in levels."

	^ heights inject: 1 into: [ :max :each | max max: each ]
]

{ #category : 'movement' }
IsoMap >> neighboursOf: aCell [

	^ {
		  (aCell + (1 @ 0)).
		  (aCell - (1 @ 0)).
		  (aCell + (0 @ 1)).
		  (aCell - (0 @ 1)) }
]

{ #category : 'movement' }
IsoMap >> pathTo: aCell parents: parents [
	"Answer the cells from the start to aCell, following the parent links back."

	| path cell |
	path := OrderedCollection with: aCell.
	cell := aCell.
	[ parents includesKey: cell ] whileTrue: [
		cell := parents at: cell.
		path addFirst: cell ].
	^ path asArray
]

{ #category : 'movement' }
IsoMap >> pathsFor: anEntity [
	"Answer a dictionary from each cell anEntity can reach in one move to the shortest path there, a sequence of cells starting with its position. Steps go to the four neighbours, one cell each, within its moveRange."

	| parents distances frontier |
	parents := Dictionary new.
	distances := Dictionary new.
	distances at: anEntity position put: 0.
	frontier := OrderedCollection with: anEntity position.
	[ frontier isEmpty ] whileFalse: [
		| cell |
		cell := frontier removeFirst.
		(distances at: cell) < anEntity moveRange ifTrue: [
			(self neighboursOf: cell) do: [ :next |
				((distances includesKey: next) not and: [ self canStep: anEntity from: cell to: next ]) ifTrue: [
					distances at: next put: (distances at: cell) + 1.
					parents at: next put: cell.
					frontier add: next ] ] ] ].
	^ distances keys inject: Dictionary new into: [ :paths :cell |
		  paths
			  at: cell put: (self pathTo: cell parents: parents);
			  yourself ]
]

{ #category : 'accessing' }
IsoMap >> raise: aRectangle to: anInteger [
	"Set the height of every cell from aRectangle origin to aRectangle corner, both included, clipped to the map."

	self cellsIn: aRectangle do: [ :cell | self heightAt: cell put: anInteger ]
]

{ #category : 'movement' }
IsoMap >> reachableCellsFor: anEntity [
	"Answer the cells anEntity can move to, its own cell excluded."

	^ (self pathsFor: anEntity) keys reject: [ :cell | cell = anEntity position ]
]
