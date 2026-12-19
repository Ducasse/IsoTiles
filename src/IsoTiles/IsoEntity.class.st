"
I represent an object standing on an isometric map: a unit, a building, a prop.

I occupy a rectangle of grid cells (`position` and `footprint`) and rise `height` pixels above the highest of them. I can walk `moveRange` cells per move and climb or drop `jump` height levels per step (4 and 1 by default; see `IsoMap>>pathsFor:`). I may carry a badge shown above me: a `badgeText` (for instance 'Knight  HP 48') outlined with a `badgeColor`, which defaults to my own color.

## Examples

```
IsoEntity exampleKnight
```

## Design Rationale

- I am drawn with my `sprite`, a `Form` standing upright on my cells and scaled to my `height` (`IsoSprites` ships a few), or without one as an extruded box (left face, right face, roof), so no art is required.
- The badge is generic (a text and a color) rather than tied to a domain such as alerts or hit points: the client decides what it says.
- `frontCell` is the cell of my footprint nearest to the viewer; `IsoMap>>entitiesAt:` uses it to place me in the painter's order.

## Usage

1. A map builder (for instance `IsoMap class>>instanceArena`) creates me and adds me with `IsoMap>>addEntity:`.
2. `IsoMapElement` reads my geometry, `badgeText` and `badgeColor` to draw me; I have a badge only when my `badgeText` is set.

I am mutable: changing my badge and sending `IsoMapElement>>map:` again updates it.
"
Class {
	#name : 'IsoEntity',
	#superclass : 'Object',
	#instVars : [
		'name',
		'position',
		'footprint',
		'height',
		'color',
		'badgeColor',
		'badgeText',
		'moveRange',
		'jump',
		'sprite'
	],
	#category : 'IsoTiles',
	#package : 'IsoTiles'
}

{ #category : 'examples' }
IsoEntity class >> exampleKnight [
	"A one-cell knight unit with its HP badge, in an inspector."

	<example>
	^ self instanceKnight inspect
]

{ #category : 'instances' }
IsoEntity class >> instanceKnight [

	<sampleInstance>
	^ self new
		  name: 'Knight';
		  position: 3 @ 10;
		  height: 26;
		  color: (Color r: 0.25 g: 0.45 b: 0.95);
		  badgeText: 'Knight  HP 48';
		  yourself
]

{ #category : 'accessing' }
IsoEntity >> badgeColor [
	"Answer the outline color of my badge, my own color unless one was set."

	^ badgeColor ifNil: [ color ]
]

{ #category : 'accessing' }
IsoEntity >> badgeColor: aColor [

	badgeColor := aColor
]

{ #category : 'accessing' }
IsoEntity >> badgeText [

	^ badgeText
]

{ #category : 'accessing' }
IsoEntity >> badgeText: aString [

	badgeText := aString
]

{ #category : 'accessing' }
IsoEntity >> color [

	^ color
]

{ #category : 'accessing' }
IsoEntity >> color: aColor [

	color := aColor
]

{ #category : 'drawing order' }
IsoEntity >> depth [
	"Answer my painter's order key: entities with a smaller depth are behind and drawn first."

	^ position x + footprint x + position y + footprint y
]

{ #category : 'accessing' }
IsoEntity >> footprint [

	^ footprint
]

{ #category : 'accessing' }
IsoEntity >> footprint: aPoint [
	"Position is the entity's back cell, the one farthest from the viewer.
	footprint is how far it extends from there. An entity with position: 8 @ 2 and footprint: 2 @ 2 covers the cells from (8,2) to (9,3),"

	footprint := aPoint
]

{ #category : 'accessing' }
IsoEntity >> frontCell [
	"Answer the cell of my footprint nearest to the viewer."

	^ position + footprint - 1
]

{ #category : 'testing' }
IsoEntity >> hasBadge [

	^ badgeText isNotNil
]

{ #category : 'accessing' }
IsoEntity >> hasSprite [

	^ sprite isNotNil
]

{ #category : 'accessing' }
IsoEntity >> height [

	^ height
]

{ #category : 'accessing' }
IsoEntity >> height: aNumber [

	height := aNumber
]

{ #category : 'initialization' }
IsoEntity >> initialize [

	super initialize.
	name := 'entity'.
	position := 0 @ 0.
	footprint := 1 @ 1.
	height := 20.
	color := Color gray.
	moveRange := 4.
	jump := 1
]

{ #category : 'accessing' }
IsoEntity >> jump [
	"Answer how many height levels I can climb or drop in one step."

	^ jump
]

{ #category : 'accessing' }
IsoEntity >> jump: anInteger [

	jump := anInteger
]

{ #category : 'accessing' }
IsoEntity >> moveRange [
	"Answer how many cells I can walk in one move."

	^ moveRange
]

{ #category : 'accessing' }
IsoEntity >> moveRange: anInteger [

	moveRange := anInteger
]

{ #category : 'accessing' }
IsoEntity >> name [

	^ name
]

{ #category : 'accessing' }
IsoEntity >> name: aString [

	name := aString
]

{ #category : 'testing' }
IsoEntity >> occupies: aCell [
	"Answer whether aCell is under my footprint."

	^ (aCell x between: position x and: position x + footprint x - 1) and: [
		  aCell y between: position y and: position y + footprint y - 1 ]
]

{ #category : 'accessing' }
IsoEntity >> position [

	^ position
]

{ #category : 'accessing' }
IsoEntity >> position: aPoint [

	position := aPoint
]

{ #category : 'printing' }
IsoEntity >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name;
		nextPut: $)
]

{ #category : 'accessing' }
IsoEntity >> sprite [

	^ sprite
]

{ #category : 'accessing' }
IsoEntity >> sprite: aFormOrNil [
	"Set the image to draw me with, standing on my cells and `height` pixels high. With nil I am drawn as a box."

	sprite := aFormOrNil
]
