"
I am a viewport on an `IsoMapElement`: I clip it and let the user pan it by dragging and zoom it with the mouse wheel, keeping the point under the mouse fixed.

## Examples

```
IsoMapView exampleArena
```

## Design Rationale

- I reuse Bloc rather than reimplementing interaction: panning is a `BlPullHandler` installed on the map element (out-of-bounds moves allowed, so a zoomed-in map can be dragged around), and zooming reacts to `BlMouseWheelEvent`.
- Zoom is a scale transformation of the map element around its top-left corner; I move the element so the point under the mouse stays put. The map element is never rebuilt when zooming, so zooming is cheap.
- `BlZoomableLayout` was not used: it fits the content to its container automatically and offers no interactive zoom.

## Usage

1. Client code creates me with `map:` (or `mapElement:` to reuse an existing `IsoMapElement`) and opens me in a space.
2. The user drags and scrolls; code can drive me with `zoomBy:at:`, `panBy:` and `resetView`.

## Invariants and Assumptions

- My zoom stays between `minZoom` and `maxZoom`.
"
Class {
	#name : 'IsoMapView',
	#superclass : 'BlElement',
	#instVars : [
		'mapElement',
		'zoom'
	],
	#category : 'IsoTiles',
	#package : 'IsoTiles'
}

{ #category : 'examples' }
IsoMapView class >> exampleArena [
	"The arena in a space: drag to pan, mouse wheel to zoom around the pointer, click a unit to see where it can go and a lit cell to walk it there."

	<example>
	| space view |
	view := self instanceArena.
	view constraintsDo: [ :c |
		c horizontal matchParent.
		c vertical matchParent ].
	space := BlSpace new.
	space title: 'Iso arena - drag to pan, wheel to zoom, click to move'.
	space extent: 900 @ 600.
	space root addChild: view.
	^ space show
]

{ #category : 'instances' }
IsoMapView class >> instanceArena [

	<sampleInstance>
	^ self new
		  map: IsoMap instanceArena;
		  yourself
]

{ #category : 'event handling' }
IsoMapView >> handleWheel: aWheelEvent [
	"Zoom in on wheel up, out on wheel down, around the mouse."

	aWheelEvent isScrollUp ifTrue: [ ^ self zoomBy: 1.1 at: aWheelEvent localPosition ].
	aWheelEvent isScrollDown ifTrue: [ ^ self zoomBy: 1 / 1.1 at: aWheelEvent localPosition ]
]

{ #category : 'initialization' }
IsoMapView >> initialize [

	super initialize.
	zoom := 1.
	self
		clipChildren: true;
		background: (Color r: 0.16 g: 0.17 b: 0.22);
		extent: 900 @ 600.
	self addEventHandlerOn: BlMouseWheelEvent do: [ :event | self handleWheel: event ]
]

{ #category : 'accessing' }
IsoMapView >> map: anIsoMap [

	self mapElement: (IsoMapElement new
		 map: anIsoMap;
		 yourself)
]

{ #category : 'accessing' }
IsoMapView >> mapElement [

	^ mapElement
]

{ #category : 'accessing' }
IsoMapView >> mapElement: anIsoMapElement [
	"Show anIsoMapElement, draggable for panning."

	mapElement ifNotNil: [ :old | self removeChild: old ].
	mapElement := anIsoMapElement.
	mapElement addEventHandler: BlPullHandler new allowOutOfBounds.
	self addChild: mapElement.
	self resetView
]

{ #category : 'accessing' }
IsoMapView >> mapPosition [
	"Answer the requested position of the map element, valid before the next layout."

	^ mapElement constraints position
]

{ #category : 'accessing' }
IsoMapView >> maxZoom [

	^ 4
]

{ #category : 'accessing' }
IsoMapView >> minZoom [

	^ 0.25
]

{ #category : 'navigating' }
IsoMapView >> panBy: aPoint [

	mapElement position: self mapPosition + aPoint
]

{ #category : 'navigating' }
IsoMapView >> resetView [
	"Back to zoom 1 with the map at my top-left corner."

	zoom := 1.
	mapElement transformDo: [ :t |
		t
			topLeftOrigin;
			scaleBy: 1 ].
	mapElement position: 0 @ 0
]

{ #category : 'accessing' }
IsoMapView >> zoom [

	^ zoom
]

{ #category : 'navigating' }
IsoMapView >> zoomBy: aFactor at: aPoint [
	"Multiply the zoom by aFactor, within the limits, keeping the map point shown at aPoint (in my coordinates) under it."

	| newZoom ratio offset |
	newZoom := zoom * aFactor min: self maxZoom max: self minZoom.
	ratio := newZoom / zoom.
	zoom := newZoom.
	mapElement transformDo: [ :t |
		t
			topLeftOrigin;
			scaleBy: zoom ].
	offset := aPoint - self mapPosition * ratio.
	mapElement position: aPoint - offset
]
