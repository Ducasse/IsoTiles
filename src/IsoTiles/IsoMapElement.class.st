"
I am a Bloc element that draws an `IsoMap` in isometric projection: each cell as a column (two side faces and a coloured top raised by its height), the entities as sprites or extruded boxes standing on the cells, and a badge above each entity that has one.

I also pick: moving the mouse highlights the cell under it (`hoveredCell`), and clicking selects the entity under it (`selectedEntity`), or clears the selection when clicking the ground. A selected unit shows the cells it can reach; clicking one slides the unit there along the shortest path, one cell every `stepDuration`.

## Examples

```
IsoMapElement exampleArena
```

## Design Rationale

- Every face and badge is a child `BlElement` with a polygon geometry. Children are added in painter's order (cell columns back to front, each followed by the entities standing in front of it, badges last) so no explicit z-index is needed and badges always stay on top.
- Building children rather than drawing on a canvas keeps the code independent from the Bloc canvas backend.
- Picking is geometric, not based on which child Bloc hit: `cellAt:` and `entityAt:` test the screen silhouette of each column, box or sprite rectangle and keep the frontmost one, so a raised column hides the cells behind it, as it does on screen.
- Mouse positions come from `BlMouseEvent>>localPosition`, which undoes my transformation, so picking stays right when an `IsoMapView` zooms and pans me.
- Terrain colors come from `IsoMapElement class>>terrainColors`; an unknown kind is drawn magenta so it shows up.

## Usage

1. Client code creates me and sends `map:`, which rebuilds all my children and clears hover and selection.
2. After changing the map (terrain, heights or badges), send `map:` again to redraw.
3. `moveSelectedEntityTo:` moves the selected unit from code; `stepDuration:` sets the pace (zero moves at once). Clicks are ignored while a unit walks (`isMoving`).
4. To react to clicks, send `whenSelectionChangedDo:` with a block taking the selected entity or nil; `selectEntity:` and `hoverCell:` also drive the selection from code.

## Implementation Notes

- The child count grows with the number of cells (3 per cell plus 3 per entity); fine for a few thousand cells. Large maps should draw the terrain into one cached element.
- A walking unit is not rebuilt: `slide:to:then:` animates its sprite or box faces, badge and outline with a `BlNumberTransition`, and `place:after:` moves its faces in the drawing order, after the front one of the two cells during the slide and after the destination once there (`slotAfterCell:`). The terrain is left alone, so a step costs about 40 ms on a 100x100 map instead of a 450 ms rebuild, and the scene after a walk is pixel-identical to a rebuild.
- `cellAt:` tests every cell, which is linear in the map size; fine for mouse moves on small maps.
- Panning an `IsoMapView` by dragging does not change the selection: Bloc turns the mouse-up that ends a drag into a drag end, not a click (`BlMouseProcessor>>handleMouseUp:`).
"
Class {
	#name : 'IsoMapElement',
	#superclass : 'BlElement',
	#instVars : [
		'map',
		'projection',
		'levelHeight',
		'hoveredCell',
		'selectedEntity',
		'hoverMarker',
		'selectionMarker',
		'selectionAction',
		'badgeCount',
		'topFaces',
		'pendingChildren',
		'reachPaths',
		'reachMarkers',
		'stepDuration',
		'isMoving',
		'entityPieces',
		'entityBadges',
		'cellSequence',
		'firstPieces'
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
	entityBadges at: anEntity put: (self addPiece: badge)
]

{ #category : 'building' }
IsoMapElement >> addBoxOf: anEntity [
	"Add an entity as an extruded box standing on its cells, and answer its pieces: left face, right face and roof."

	| p f base up left front right back |
	p := anEntity position.
	f := anEntity footprint.
	base := self lift: (map baseHeightOf: anEntity).
	up := 0 @ anEntity height negated.
	back := (projection gridToScreen: p) + base.
	right := (projection gridToScreen: p + (f x @ 0)) + base.
	front := (projection gridToScreen: p + f) + base.
	left := (projection gridToScreen: p + (0 @ f y)) + base.
	^ {
		  (self
			   addPolygon: {
				   left.
				   front.
				   (front + up).
				   (left + up) }
			   color: (anEntity color adjustBrightness: -0.15)).
		  (self
			   addPolygon: {
				   front.
				   right.
				   (right + up).
				   (front + up) }
			   color: (anEntity color adjustBrightness: -0.3)).
		  (self
			   addPolygon: {
				   (back + up).
				   (right + up).
				   (front + up).
				   (left + up) }
			   color: anEntity color) }
]

{ #category : 'building' }
IsoMapElement >> addColumn: aCell [
	"Add a cell as a column: its left and right side faces down to the ground, then its top diamond. Remember its first piece, to place moving units, and its top face, for the markers."

	| corners up color |
	corners := projection cornersOfCell: aCell.
	up := self lift: (map heightAt: aCell).
	color := self colorOfTerrain: (map at: aCell) at: aCell.
	cellSequence add: aCell.
	firstPieces at: aCell put: (self
		 addPolygon: {
			 ((corners at: 4) + up).
			 ((corners at: 3) + up).
			 (corners at: 3).
			 (corners at: 4) }
		 color: (Color r: 0.45 g: 0.36 b: 0.28)).
	self
		addPolygon: {
			((corners at: 3) + up).
			((corners at: 2) + up).
			(corners at: 2).
			(corners at: 3) }
		color: (Color r: 0.33 g: 0.26 b: 0.2).
	topFaces at: aCell put: (self addPolygon: (self topOfCell: aCell) color: color)
]

{ #category : 'building' }
IsoMapElement >> addEntity: anEntity [
	"Add the pieces of an entity: its sprite when it has one, a box otherwise. Remember them so a move can slide them."

	entityPieces at: anEntity put: (anEntity hasSprite
		 ifTrue: [ { (self addSpriteOf: anEntity) } ]
		 ifFalse: [ self addBoxOf: anEntity ])
]

{ #category : 'selection' }
IsoMapElement >> addMarker: anElement [
	"Add a hover or selection marker above the map and the entities but below the badges, so labels stay readable."

	self addChild: anElement at: self childrenCount - badgeCount + 1
]

{ #category : 'building' }
IsoMapElement >> addPiece: anElement [
	"Add a drawn piece: collect it while rebuilding, add it at once otherwise."

	pendingChildren ifNil: [ self addChild: anElement ] ifNotNil: [ :pending | pending add: anElement ].
	^ anElement
]

{ #category : 'building' }
IsoMapElement >> addPolygon: points color: aColor [
	"Add a piece filling the polygon of screen points with aColor, and answer it."

	^ self addPiece: ((self polygonElement: points)
		   background: aColor;
		   yourself)
]

{ #category : 'building' }
IsoMapElement >> addSpriteOf: anEntity [
	"Add and answer the sprite of an entity, upright on its cells. The image keeps its own size and is scaled by a transformation, as an image background always draws at its own size; it stays sharp when zoomed in."

	| area scale image |
	area := self spriteBoundsOf: anEntity.
	scale := anEntity height / anEntity sprite height.
	image := anEntity sprite asElement.
	image transformDo: [ :t |
		t
			topLeftOrigin;
			scaleBy: scale ].
	^ self addPiece: (BlElement new
		   extent: area extent;
		   position: area origin;
		   clipChildren: false;
		   addChild: image;
		   yourself)
]

{ #category : 'picking' }
IsoMapElement >> cellAt: aPoint [
	"Answer the frontmost cell drawn at aPoint, in my local coordinates, or nil. A raised column hides the cells behind it."

	| hit |
	hit := nil.
	map cellsDo: [ :cell | (self polygon: (self silhouetteOfCell: cell) includes: aPoint) ifTrue: [ hit := cell ] ].
	^ hit
]

{ #category : 'movement' }
IsoMapElement >> clearReach [

	reachMarkers do: [ :each | each removeFromParent ].
	reachMarkers := OrderedCollection new.
	reachPaths := Dictionary new
]

{ #category : 'event handling' }
IsoMapElement >> clickAt: aPoint [
	"A click on a unit selects it; on a cell the selected unit can reach, moves it there; anywhere else clears the selection. Clicks are ignored while a unit moves."

	| cell |
	isMoving ifTrue: [ ^ self ].
	(self entityAt: aPoint) ifNotNil: [ :entity | ^ self selectEntity: entity ].
	cell := self cellAt: aPoint.
	(cell isNotNil and: [ self reachableCells includes: cell ]) ifTrue: [ ^ self moveSelectedEntityTo: cell ].
	self selectEntity: nil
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

{ #category : 'picking' }
IsoMapElement >> entityAt: aPoint [
	"Answer the frontmost entity drawn at aPoint, in my local coordinates, or nil."

	^ map entitiesInDrawOrder reversed
		  detect: [ :each | self polygon: (self silhouetteOfEntity: each) includes: aPoint ]
		  ifNone: [ nil ]
]

{ #category : 'building' }
IsoMapElement >> fitToMap [
	"Place the projection origin and size myself so the whole map, its highest column and its badges fit."

	| halfWidth halfHeight span top |
	halfWidth := projection tileWidth / 2.
	halfHeight := projection tileHeight / 2.
	span := map extent x + map extent y.
	top := map maxHeight * levelHeight.
	projection origin: map extent y * halfWidth + 20 @ (top + 70).
	self extent: span * halfWidth + 40 @ (span * halfHeight + top + 100)
]

{ #category : 'selection' }
IsoMapElement >> hoverCell: aCellOrNil [
	"Highlight the top face of a cell, or remove the highlight when given nil. The highlight sits right above that face, so what stands in front of the cell still covers it."

	aCellOrNil = hoveredCell ifTrue: [ ^ self ].
	hoveredCell := aCellOrNil.
	hoverMarker ifNotNil: [ :m | m removeFromParent ].
	hoverMarker := nil.
	aCellOrNil ifNil: [ ^ self ].
	hoverMarker := (self polygonElement: (self topOfCell: aCellOrNil))
		               background: (Color yellow alpha: 0.35);
		               border: (BlBorder paint: Color yellow width: 1);
		               yourself.
	self addChild: hoverMarker at: (self children indexOf: (topFaces at: aCellOrNil)) + 1
]

{ #category : 'accessing' }
IsoMapElement >> hoverMarker [

	^ hoverMarker
]

{ #category : 'accessing' }
IsoMapElement >> hoveredCell [

	^ hoveredCell
]

{ #category : 'initialization' }
IsoMapElement >> initialize [

	super initialize.
	projection := IsoProjection new.
	levelHeight := 14.
	selectionAction := [ :entity |  ].
	stepDuration := 150 milliSeconds.
	isMoving := false.
	self background: (Color r: 0.16 g: 0.17 b: 0.22).
	self
		addEventHandlerOn: BlMouseMoveEvent do: [ :event | self hoverCell: (self cellAt: event localPosition) ];
		addEventHandlerOn: BlMouseLeaveEvent do: [ :event | self hoverCell: nil ];
		addEventHandlerOn: BlClickEvent do: [ :event | self clickAt: event localPosition ]
]

{ #category : 'accessing' }
IsoMapElement >> isMoving [

	^ isMoving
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

{ #category : 'movement' }
IsoMapElement >> move: pieces from: starts by: anOffset then: aBlock [
	"Move each piece from its start position by anOffset, animated over stepDuration when I am shown, then evaluate aBlock."

	| finish |
	finish := [
		          pieces with: starts do: [ :each :start | each position: start + anOffset ].
		          aBlock value ].
	(stepDuration isZero or: [ self isAttachedToSceneGraph not ]) ifTrue: [ ^ finish value ].
	self addAnimation: (BlNumberTransition new
		 from: 0;
		 to: 1;
		 duration: stepDuration;
		 onStepDo: [ :t :element | pieces with: starts do: [ :each :start | each position: start + (anOffset * t) ] ];
		 onFinishedDo: finish;
		 yourself)
]

{ #category : 'movement' }
IsoMapElement >> moveSelectedEntityTo: aCell [
	"Walk the selected unit to aCell along the shortest path, one cell per step."

	| path |
	path := reachPaths at: aCell.
	isMoving := true.
	self clearReach.
	self walk: selectedEntity along: path allButFirst
]

{ #category : 'movement' }
IsoMapElement >> movingPiecesOf: anEntity [
	"Answer the elements that slide with anEntity: its faces, its badge and its selection outline."

	| pieces |
	pieces := OrderedCollection withAll: (entityPieces at: anEntity).
	entityBadges at: anEntity ifPresent: [ :badge | pieces add: badge ].
	(anEntity == selectedEntity and: [ selectionMarker isNotNil ]) ifTrue: [ pieces add: selectionMarker ].
	^ pieces
]

{ #category : 'movement' }
IsoMapElement >> place: anEntity after: aCell [
	"Move the faces of anEntity in the drawing order, right after what is drawn for aCell. Each one goes just before the next cell, so they keep their order."

	| pieces |
	pieces := entityPieces at: anEntity.
	pieces do: [ :each | self removeChild: each ].
	pieces do: [ :each | self addChild: each at: (self slotAfterCell: aCell) ]
]

{ #category : 'geometry' }
IsoMapElement >> polygon: points includes: aPoint [
	"Answer whether aPoint lies inside or on the convex polygon whose vertices are points, in clockwise screen order."

	^ (1 to: points size) allSatisfy: [ :i |
		  | a b next cross |
		  a := points at: i.
		  next := (i \\ points size) + 1.
		  b := points at: next.
		  cross := ((b x - a x) * (aPoint y - a y)) - ((b y - a y) * (aPoint x - a x)).
		  cross >= 0 ]
]

{ #category : 'building' }
IsoMapElement >> polygonElement: points [
	"Answer an element covering the polygon of screen points, positioned in my coordinates."

	| topLeft |
	topLeft := points inject: points first into: [ :m :p | m min: p ].
	^ BlElement new
		  geometry: (BlPolygonGeometry vertices: (points collect: [ :p | p - topLeft ]));
		  position: topLeft;
		  extent: (points inject: points first into: [ :m :p | m max: p ]) - topLeft;
		  yourself
]

{ #category : 'accessing' }
IsoMapElement >> projection [

	^ projection
]

{ #category : 'accessing' }
IsoMapElement >> reachableCells [
	"Answer the cells the selected unit can move to, as shown in blue."

	^ reachPaths keys reject: [ :cell | selectedEntity isNotNil and: [ cell = selectedEntity position ] ]
]

{ #category : 'building' }
IsoMapElement >> rebuild [
	"Recreate my children in painter's order: each cell column back to front, the entities standing in front of it right after it, and all badges last. Hover and selection are cleared. The pieces are collected first and added in one addChildren:, since adding them one by one copies the children array each time."

	| byFrontCell |
	self removeChildren.
	self resetPicking.
	self fitToMap.
	pendingChildren := OrderedCollection new.
	byFrontCell := map entitiesByFrontCell.
	map cellsDo: [ :cell |
		self addColumn: cell.
		(byFrontCell at: cell ifAbsent: [ #(  ) ]) do: [ :each | self addEntity: each ] ].
	map entitiesInDrawOrder do: [ :each |
		each hasBadge ifTrue: [
			self addBadgeFor: each.
			badgeCount := badgeCount + 1 ] ].
	self addChildren: pendingChildren.
	pendingChildren := nil
]

{ #category : 'building' }
IsoMapElement >> redrawKeepingSelection [
	"Rebuild after the map changed, keeping the hovered cell and the selected entity."

	| selected hovered |
	selected := selectedEntity.
	hovered := hoveredCell.
	self rebuild.
	self hoverCell: hovered.
	self showSelection: selected
]

{ #category : 'building' }
IsoMapElement >> resetPicking [

	hoveredCell := nil.
	selectedEntity := nil.
	hoverMarker := nil.
	selectionMarker := nil.
	reachPaths := Dictionary new.
	reachMarkers := OrderedCollection new.
	badgeCount := 0.
	topFaces := Dictionary new.
	firstPieces := Dictionary new.
	cellSequence := OrderedCollection new.
	entityPieces := IdentityDictionary new.
	entityBadges := IdentityDictionary new
]

{ #category : 'movement' }
IsoMapElement >> screenOffsetFrom: aCell to: anotherCell [
	"Answer how far a unit moves on screen when it steps from aCell to anotherCell, height included."

	^ (projection gridToScreen: anotherCell) + (self lift: (map heightAt: anotherCell))
	  - ((projection gridToScreen: aCell) + (self lift: (map heightAt: aCell)))
]

{ #category : 'selection' }
IsoMapElement >> selectEntity: anEntityOrNil [
	"Select an entity, showing its outline and the cells it can reach, or clear the selection when given nil, and tell the selection action."

	anEntityOrNil = selectedEntity ifTrue: [ ^ self ].
	self showSelection: anEntityOrNil.
	selectionAction value: anEntityOrNil
]

{ #category : 'accessing' }
IsoMapElement >> selectedEntity [

	^ selectedEntity
]

{ #category : 'accessing' }
IsoMapElement >> selectionMarker [

	^ selectionMarker
]

{ #category : 'movement' }
IsoMapElement >> showReachOf: anEntity [
	"Tint the top face of each cell anEntity can move to, right above that face so what stands in front still covers it."

	reachPaths := map pathsFor: anEntity.
	reachMarkers := self reachableCells collect: [ :cell |
		                | marker |
		                marker := (self polygonElement: (self topOfCell: cell))
			                          background: (Color white alpha: 0.3);
			                          border: (BlBorder paint: (Color white alpha: 0.7) width: 1);
			                          yourself.
		                self addChild: marker at: (self children indexOf: (topFaces at: cell)) + 1.
		                marker ]
]

{ #category : 'selection' }
IsoMapElement >> showSelection: anEntityOrNil [
	"Draw the selection outline and the reachable cells of anEntityOrNil, replacing the previous ones, without telling the selection action."

	selectedEntity := anEntityOrNil.
	selectionMarker ifNotNil: [ :m | m removeFromParent ].
	selectionMarker := nil.
	self clearReach.
	anEntityOrNil ifNil: [ ^ self ].
	selectionMarker := (self polygonElement: (self silhouetteOfEntity: anEntityOrNil))
		                   border: (BlBorder paint: Color white width: 2);
		                   yourself.
	self addMarker: selectionMarker.
	isMoving ifFalse: [ self showReachOf: anEntityOrNil ]
]

{ #category : 'picking' }
IsoMapElement >> silhouetteOfBoxOf: anEntity [

	| p f base up |
	p := anEntity position.
	f := anEntity footprint.
	base := self lift: (map baseHeightOf: anEntity).
	up := 0 @ anEntity height negated.
	^ {
		  ((projection gridToScreen: p) + base + up).
		  ((projection gridToScreen: p + (f x @ 0)) + base + up).
		  ((projection gridToScreen: p + (f x @ 0)) + base).
		  ((projection gridToScreen: p + f) + base).
		  ((projection gridToScreen: p + (0 @ f y)) + base).
		  ((projection gridToScreen: p + (0 @ f y)) + base + up) }
]

{ #category : 'geometry' }
IsoMapElement >> silhouetteOfCell: aCell [
	"Answer the outline of a cell column as seen on screen: its top face and its two side faces down to the ground."

	| ground top |
	ground := projection cornersOfCell: aCell.
	top := self topOfCell: aCell.
	^ {
		  top first.
		  top second.
		  ground second.
		  ground third.
		  ground fourth.
		  top fourth }
]

{ #category : 'geometry' }
IsoMapElement >> silhouetteOfEntity: anEntity [
	"Answer the outline of an entity as seen on screen: the rectangle of its sprite, or the outline of its box."

	^ anEntity hasSprite
		  ifTrue: [
			  (self spriteBoundsOf: anEntity) in: [ :b |
				  {
					  b topLeft.
					  b topRight.
					  b bottomRight.
					  b bottomLeft } ] ]
		  ifFalse: [ self silhouetteOfBoxOf: anEntity ]
]

{ #category : 'movement' }
IsoMapElement >> slide: anEntity to: aCell then: aBlock [
	"Slide anEntity from its cell to the adjacent aCell over stepDuration, then evaluate aBlock. While it slides it is drawn after the front one of the two cells; once there, after aCell."

	| from offset pieces starts |
	from := anEntity position.
	offset := self screenOffsetFrom: from to: aCell.
	pieces := self movingPiecesOf: anEntity.
	starts := pieces collect: [ :each | each constraints position ].
	self place: anEntity after: (from x + from y >= (aCell x + aCell y)
		 ifTrue: [ from ]
		 ifFalse: [ aCell ]).
	self
		move: pieces
		from: starts
		by: offset
		then: [
			anEntity position: aCell.
			self place: anEntity after: aCell.
			aBlock value ]
]

{ #category : 'movement' }
IsoMapElement >> slotAfterCell: aCell [
	"Answer the child index right after everything drawn for aCell: before the first piece of the next cell, or before the selection outline and the badges after the last cell."

	| next |
	next := cellSequence after: aCell ifAbsent: [ nil ].
	next ifNotNil: [ ^ self children indexOf: (firstPieces at: next) ].
	selectionMarker ifNotNil: [ :marker | ^ self children indexOf: marker ].
	^ self childrenCount - badgeCount + 1
]

{ #category : 'building' }
IsoMapElement >> spriteBoundsOf: anEntity [
	"Answer where the sprite of an entity is drawn: `height` pixels high, in proportion, its bottom centered on the footprint."

	| foot width |
	foot := (projection gridToScreen: anEntity position + (anEntity footprint / 2)) + (self lift: (map baseHeightOf: anEntity)).
	width := anEntity sprite width * anEntity height / anEntity sprite height.
	^ foot - (width / 2 @ anEntity height) extent: width @ anEntity height
]

{ #category : 'accessing' }
IsoMapElement >> stepDuration: aDuration [
	"Set how long a moving unit stays on each cell of its path. Zero moves it at once."

	stepDuration := aDuration
]

{ #category : 'geometry' }
IsoMapElement >> topOfCell: aCell [
	"Answer the four screen corners (top, right, bottom, left) of the top face of a cell column."

	| up |
	up := self lift: (map heightAt: aCell).
	^ (projection cornersOfCell: aCell) collect: [ :p | p + up ]
]

{ #category : 'movement' }
IsoMapElement >> walk: anEntity along: cells [
	"Slide anEntity along cells, one adjacent cell after the other, then show its selection and new reach. Nothing is rebuilt on the way."

	cells ifEmpty: [
		isMoving := false.
		^ self showSelection: anEntity ].
	self slide: anEntity to: cells first then: [ self walk: anEntity along: cells allButFirst ]
]

{ #category : 'selection' }
IsoMapElement >> whenSelectionChangedDo: aBlock [
	"Evaluate aBlock with the newly selected entity, or nil, each time the selection changes."

	selectionAction := aBlock
]
