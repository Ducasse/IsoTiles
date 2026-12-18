"
I test picking in `IsoMapElement`: which cell or entity lies under a point (tile heights included), and the hover and selection driven by simulated mouse events, also through a zoomed `IsoMapView`.
setUp builds a flat 4x4 map with one knight at 1@1, shown in a headless `BlSpace`.
"
Class {
	#name : 'IsoMapElementPickingTest',
	#superclass : 'BlSpaceTestCase',
	#instVars : [
		'map',
		'element'
	],
	#category : 'IsoTiles-Tests',
	#package : 'IsoTiles-Tests'
}

{ #category : 'helpers' }
IsoMapElementPickingTest >> centerOfEntity: anEntity [

	^ ((element silhouetteOfEntity: anEntity) inject: 0 @ 0 into: [ :sum :p | sum + p ]) / 6
]

{ #category : 'helpers' }
IsoMapElementPickingTest >> centerOfTop: aCell [
	"Answer the center of the top face of a cell, in the element coordinates."

	^ ((element topOfCell: aCell) inject: 0 @ 0 into: [ :sum :p | sum + p ]) / 4
]

{ #category : 'running' }
IsoMapElementPickingTest >> setUp [

	super setUp.
	map := IsoMap new extent: 4 @ 4.
	map addEntity: (IsoEntity new
		 name: 'Knight';
		 position: 1 @ 1;
		 yourself).
	element := IsoMapElement new
		           map: map;
		           yourself.
	space root addChild: element.
	space settle
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testCellAtFlatMap [

	self assert: (element cellAt: (self centerOfTop: 0 @ 0)) equals: 0 @ 0.
	self assert: (element cellAt: (self centerOfTop: 3 @ 1)) equals: 3 @ 1.
	self assert: (element cellAt: -10 @ -10) isNil
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testClickOnGroundClearsSelection [
	"A click on a cell the selected unit cannot reach clears the selection."

	map entities first moveRange: 1.
	element selectEntity: map entities first.
	element eventSimulator clickAt: (self centerOfTop: 3 @ 3).
	space settle.
	self assert: element selectedEntity isNil
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testClickSelectsEntityAndNotifies [

	| knight notified |
	knight := map entities first.
	notified := nil.
	element whenSelectionChangedDo: [ :entity | notified := entity ].
	element eventSimulator clickAt: (self centerOfEntity: knight).
	space settle.
	self assert: element selectedEntity equals: knight.
	self assert: notified equals: knight
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testEntityAt [

	| knight |
	knight := map entities first.
	self assert: (element entityAt: (self centerOfEntity: knight)) equals: knight.
	self assert: (element entityAt: (self centerOfTop: 3 @ 3)) isNil
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testHoverIsDrawnBelowEntityInFront [
	"Hovering the cell behind a unit must not paint over the unit."

	| knightRoof |
	element hoverCell: 0 @ 1.
	knightRoof := element children detect: [ :child | child background paint color = map entities first color ].
	self assert: (element children indexOf: element hoverMarker) < (element children indexOf: knightRoof)
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testMouseMoveHoversCell [

	element eventSimulator mouseMoveAt: (self centerOfTop: 2 @ 3).
	space settle.
	self assert: element hoveredCell equals: 2 @ 3
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testPickingThroughZoomedView [
	"In a zoomed and panned view, the mouse position is converted back through the transformation."

	| view inner target |
	element removeFromParent.
	view := IsoMapView new
		        map: map;
		        yourself.
	space root addChild: view.
	space settle.
	view zoomBy: 2 at: 0 @ 0.
	view panBy: 15 @ 10.
	space settle.
	inner := view mapElement.
	target := inner localPointToGlobal: ((inner topOfCell: 3 @ 0) inject: 0 @ 0 into: [ :s :p | s + p ]) / 4.
	inner eventSimulator mouseMoveAt: target.
	space settle.
	self assert: inner hoveredCell equals: 3 @ 0
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testRaisedCellHidesCellBehind [
	"The top of a raised column is drawn over the ground of a cell behind it: picking answers the column. Flattened again, the same spot shows the cell 1@1 behind it."

	| offset |
	map heightAt: 2 @ 2 put: 4.
	element map: map.
	offset := (self centerOfTop: 2 @ 2) - element projection origin.
	self assert: (element cellAt: element projection origin + offset) equals: 2 @ 2.
	map heightAt: 2 @ 2 put: 1.
	element map: map.
	self assert: (element cellAt: element projection origin + offset) equals: 1 @ 1
]

{ #category : 'tests' }
IsoMapElementPickingTest >> testSelectionIsDrawnBelowBadges [
	"The selection outline goes under the badges so the selected unit's label stays readable."

	| knight markerIndex |
	knight := map entities first.
	knight badgeText: 'Knight'.
	element map: map.
	element hoverCell: 0 @ 0.
	element selectEntity: knight.
	markerIndex := element children indexOf: element selectionMarker.
	self assert: markerIndex equals: element childrenCount - 1.
	self assert: element children last class equals: BlElement.
	self assert: element children last children first class equals: BlTextElement
]
