"
I test panning and zooming of `IsoMapView`, through its API and through simulated drag and mouse wheel events (Bloc `eventSimulator`). The view is shown in a `BlSpace` on a headless host (`BlSpaceTestCase`).
"
Class {
	#name : 'IsoMapViewTest',
	#superclass : 'BlSpaceTestCase',
	#instVars : [
		'view'
	],
	#category : 'IsoTiles-Tests',
	#package : 'IsoTiles-Tests'
}

{ #category : 'helpers' }
IsoMapViewTest >> mapPointUnder: aPoint [
	"Answer the point of the map element drawn at aPoint of the view."

	^ aPoint - view mapPosition / view zoom
]

{ #category : 'running' }
IsoMapViewTest >> setUp [

	super setUp.
	view := IsoMapView new
		        map: (IsoMap new extent: 4 @ 4);
		        yourself.
	space root addChild: view.
	space settle
]

{ #category : 'tests' }
IsoMapViewTest >> testDragPans [

	view mapElement eventSimulator dragBy: (BlVector x: 40 y: 25).
	space settle.
	self assert: view mapPosition equals: 40 @ 25
]

{ #category : 'tests' }
IsoMapViewTest >> testDragStartingOnUnitPansWithoutSelecting [
	"Bloc ends a drag with a drag end, not a click, so panning does not select the unit under the mouse."

	| map knight inner start |
	map := IsoMap new extent: 4 @ 4.
	knight := map addEntity: (IsoEntity new
		           position: 1 @ 1;
		           yourself).
	view map: map.
	space settle.
	inner := view mapElement.
	start := inner localPointToGlobal: ((inner silhouetteOfEntity: knight) inject: 0 @ 0 into: [ :sum :p | sum + p ]) / 6.
	inner eventSimulator mouseDownAt: start.
	inner eventSimulator mouseMoveFrom: start to: start + (40 @ 30).
	inner eventSimulator mouseUpAt: start + (40 @ 30).
	space settle.
	self assert: view mapPosition equals: 40 @ 30.
	self assert: inner selectedEntity isNil
]

{ #category : 'tests' }
IsoMapViewTest >> testResetView [

	view
		zoomBy: 2 at: 50 @ 50;
		panBy: 30 @ 10.
	view resetView.
	self assert: view zoom equals: 1.
	self assert: view mapPosition equals: 0 @ 0
]

{ #category : 'tests' }
IsoMapViewTest >> testWheelDownZoomsOut [

	view eventSimulator mouseWheelBy: (BlVector x: 0 y: -1).
	space settle.
	self assert: view zoom < 1
]

{ #category : 'tests' }
IsoMapViewTest >> testWheelUpZoomsIn [

	view eventSimulator mouseWheelBy: (BlVector x: 0 y: 1).
	space settle.
	self assert: view zoom > 1
]

{ #category : 'tests' }
IsoMapViewTest >> testZoomIsClamped [

	view zoomBy: 100 at: 0 @ 0.
	self assert: view zoom equals: view maxZoom.
	view zoomBy: 1 / 1000 at: 0 @ 0.
	self assert: view zoom equals: view minZoom
]

{ #category : 'tests' }
IsoMapViewTest >> testZoomKeepsPointUnderMouse [

	| before |
	before := self mapPointUnder: 120 @ 80.
	view zoomBy: 2 at: 120 @ 80.
	self assert: view zoom equals: 2.
	self assert: (self mapPointUnder: 120 @ 80) equals: before
]

{ #category : 'tests' }
IsoMapViewTest >> testZoomScalesMapBounds [

	| map |
	view zoomBy: 2 at: 0 @ 0.
	space settle.
	map := view mapElement.
	self assert: (map localBoundsToParent: map boundsInLocal copy) extent equals: map extent * 2
]
