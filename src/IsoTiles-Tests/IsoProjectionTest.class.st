"
I test the grid/screen conversion of `IsoProjection`, including that `screenToGrid:` inverts `gridToScreen:`.
"
Class {
	#name : 'IsoProjectionTest',
	#superclass : 'TestCase',
	#category : 'IsoTiles-Tests',
	#package : 'IsoTiles-Tests'
}

{ #category : 'tests' }
IsoProjectionTest >> testCornersOfCell [

	| corners |
	corners := IsoProjection new cornersOfCell: 0 @ 0.
	self assert: corners equals: {
		(0 @ 0).
		(32 @ 16).
		(0 @ 32).
		(-32 @ 16) }
]

{ #category : 'tests' }
IsoProjectionTest >> testGridToScreen [

	| proj |
	proj := IsoProjection new
		        origin: 100 @ 10;
		        yourself.
	self assert: (proj gridToScreen: 0 @ 0) equals: 100 @ 10.
	self assert: (proj gridToScreen: 1 @ 0) equals: 132 @ 26.
	self assert: (proj gridToScreen: 0 @ 1) equals: 68 @ 26.
	self assert: (proj gridToScreen: 2 @ 3) equals: 68 @ 90
]

{ #category : 'tests' }
IsoProjectionTest >> testScreenToGridInvertsGridToScreen [

	| proj |
	proj := IsoProjection new
		        origin: 100 @ 10;
		        yourself.
	{
		(0 @ 0).
		(3 @ 5).
		(7 @ 2).
		(5 / 2 @ (1 / 2)) } do: [ :p | self assert: (proj screenToGrid: (proj gridToScreen: p)) equals: p ]
]
