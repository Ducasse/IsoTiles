"
I test unit movement in `IsoMapElement` through simulated clicks: selecting a unit shows its reachable cells, clicking one walks the unit there, clicks are ignored while it walks. Where reach comes from is tested in `IsoMapMovementTest`.
setUp builds a flat 6x6 map with one unit at 1@1 (range 2), in a headless `BlSpace`, with an instant step duration; the animated test sets its own.
"
Class {
	#name : 'IsoMapElementMovementTest',
	#superclass : 'BlSpaceTestCase',
	#instVars : [
		'map',
		'element',
		'unit'
	],
	#category : 'IsoTiles-Tests',
	#package : 'IsoTiles-Tests'
}

{ #category : 'helpers' }
IsoMapElementMovementTest >> centerOfCell: aCell [

	^ ((element topOfCell: aCell) inject: 0 @ 0 into: [ :sum :p | sum + p ]) / 4
]

{ #category : 'helpers' }
IsoMapElementMovementTest >> clickCell: aCell [

	element eventSimulator clickAt: (element localPointToGlobal: (self centerOfCell: aCell)).
	space settle
]

{ #category : 'helpers' }
IsoMapElementMovementTest >> clickUnit [

	| center |
	center := ((element silhouetteOfEntity: unit) inject: 0 @ 0 into: [ :sum :p | sum + p ]) / 6.
	element eventSimulator clickAt: (element localPointToGlobal: center).
	space settle
]

{ #category : 'running' }
IsoMapElementMovementTest >> setUp [

	super setUp.
	map := IsoMap new extent: 6 @ 6.
	unit := map addEntity: (IsoEntity new
		         name: 'Knight';
		         position: 1 @ 1;
		         moveRange: 2;
		         yourself).
	element := IsoMapElement new
		           map: map;
		           stepDuration: Duration zero;
		           yourself.
	space root addChild: element.
	space settle
]

{ #category : 'tests' }
IsoMapElementMovementTest >> testAnimatedMoveWalksStepByStep [
	"The unit slides one cell per step duration; its position changes when a step ends, and settle waits for the animations."

	element stepDuration: 20 milliSeconds.
	self clickUnit.
	element clickAt: (self centerOfCell: 3 @ 1).
	self assert: element isMoving.
	self assert: unit position equals: 1 @ 1.
	space settle.
	self deny: element isMoving.
	self assert: unit position equals: 3 @ 1.
	self assert: element selectedEntity equals: unit
]

{ #category : 'tests' }
IsoMapElementMovementTest >> testClickReachableCellMovesUnit [

	self clickUnit.
	self clickCell: 2 @ 2.
	self assert: unit position equals: 2 @ 2.
	self assert: element selectedEntity equals: unit.
	self assert: (element reachableCells includes: 4 @ 2)
]

{ #category : 'tests' }
IsoMapElementMovementTest >> testClickUnreachableCellClearsSelection [

	self clickUnit.
	self clickCell: 5 @ 5.
	self assert: unit position equals: 1 @ 1.
	self assert: element selectedEntity isNil.
	self assertEmpty: element reachableCells
]

{ #category : 'tests' }
IsoMapElementMovementTest >> testClicksAreIgnoredWhileMoving [

	element stepDuration: 20 milliSeconds.
	self clickUnit.
	element clickAt: (self centerOfCell: 3 @ 1).
	element clickAt: (self centerOfCell: 5 @ 5).
	self assert: element selectedEntity equals: unit.
	space settle.
	self assert: unit position equals: 3 @ 1
]

{ #category : 'tests' }
IsoMapElementMovementTest >> testSceneAfterWalkMatchesRebuild [
	"After a walk, every piece is where a fresh rebuild would put it, in the same drawing order."

	| walked rebuilt |
	map heightAt: 2 @ 2 put: 2.
	map addEntity: (IsoEntity new
		 position: 3 @ 3;
		 badgeText: 'Imp';
		 yourself).
	unit badgeText: 'Knight'.
	element map: map.
	space settle.
	element selectEntity: unit.
	element moveSelectedEntityTo: 2 @ 2.
	element selectEntity: nil.
	space settle.
	walked := element asForm.
	rebuilt := (IsoMapElement new
		            map: map;
		            yourself) asForm.
	self assert: unit position equals: 2 @ 2.
	self assert: walked bits equals: rebuilt bits
]

{ #category : 'tests' }
IsoMapElementMovementTest >> testSelectingShowsReach [

	self clickUnit.
	self assert: element selectedEntity equals: unit.
	self assert: element reachableCells size equals: (map reachableCellsFor: unit) size.
	self assert: (element reachableCells includes: 3 @ 1)
]

{ #category : 'tests' }
IsoMapElementMovementTest >> testWalkDoesNotRebuild [
	"An animated walk keeps the terrain elements and ends with the scene a rebuild would draw."

	| terrainPiece |
	element stepDuration: 20 milliSeconds.
	terrainPiece := element children first.
	self clickUnit.
	element clickAt: (self centerOfCell: 3 @ 1).
	space settle.
	element selectEntity: nil.
	space settle.
	self assert: unit position equals: 3 @ 1.
	self assert: element children first identicalTo: terrainPiece.
	self assert: element asForm bits equals: (IsoMapElement new
		 map: map;
		 yourself) asForm bits
]
