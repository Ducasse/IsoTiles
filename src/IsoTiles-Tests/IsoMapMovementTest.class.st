"
I test where a unit of an `IsoMap` can move (`pathsFor:`, `reachableCellsFor:`): move range, water, the jump limit on height differences, and cells taken by other units.
setUp builds a flat 7x7 map with a unit at 3@3 (range 2, jump 1).
"
Class {
	#name : 'IsoMapMovementTest',
	#superclass : 'TestCase',
	#instVars : [
		'map',
		'unit'
	],
	#category : 'IsoTiles-Tests',
	#package : 'IsoTiles-Tests'
}

{ #category : 'running' }
IsoMapMovementTest >> setUp [

	super setUp.
	map := IsoMap new extent: 7 @ 7.
	unit := map addEntity: (IsoEntity new
		         position: 3 @ 3;
		         moveRange: 2;
		         yourself)
]

{ #category : 'tests' }
IsoMapMovementTest >> testJumpLimitsClimbing [

	map heightAt: 4 @ 3 put: 3.
	self deny: ((map reachableCellsFor: unit) includes: 4 @ 3).
	unit jump: 2.
	self assert: ((map reachableCellsFor: unit) includes: 4 @ 3)
]

{ #category : 'tests' }
IsoMapMovementTest >> testOtherUnitsBlock [
	"A unit cannot stand on another unit's cell and walks around it."

	map addEntity: (IsoEntity new
		 position: 4 @ 3;
		 yourself).
	self deny: ((map reachableCellsFor: unit) includes: 4 @ 3).
	unit moveRange: 4.
	self assert: ((map pathsFor: unit) at: 5 @ 3) size equals: 5
]

{ #category : 'tests' }
IsoMapMovementTest >> testPathsAreShortest [

	| path |
	path := (map pathsFor: unit) at: 4 @ 4.
	self assert: path size equals: 3.
	self assert: path first equals: 3 @ 3.
	self assert: path last equals: 4 @ 4
]

{ #category : 'tests' }
IsoMapMovementTest >> testReachIsADiamondOfRange [
	"On a flat open map, range 2 reaches the 12 cells at a walking distance of 1 or 2."

	| cells |
	cells := map reachableCellsFor: unit.
	self assert: cells size equals: 12.
	self assert: (cells includes: 5 @ 3).
	self assert: (cells includes: 4 @ 4).
	self deny: (cells includes: 5 @ 4).
	self deny: (cells includes: 3 @ 3)
]

{ #category : 'tests' }
IsoMapMovementTest >> testWaterBlocks [

	map fill: (4 @ 0 corner: 4 @ 6) with: #water.
	(map reachableCellsFor: unit) do: [ :cell | self assert: cell x < 4 ]
]
