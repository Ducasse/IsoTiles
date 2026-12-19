"
I test entities drawn with a sprite: `IsoSprites`, and how `IsoMapElement` draws, picks and moves them.
setUp builds a flat 4x4 map with one unit wearing a plain red 20x40 image, not the shipped sprites. The element is not in a space, so moves are immediate.
"
Class {
	#name : 'IsoSpriteTest',
	#superclass : 'TestCase',
	#instVars : [
		'map',
		'unit',
		'element'
	],
	#category : 'IsoTiles-Tests',
	#package : 'IsoTiles-Tests'
}

{ #category : 'running' }
IsoSpriteTest >> setUp [

	super setUp.
	map := IsoMap new extent: 4 @ 4.
	unit := IsoEntity new
		        position: 1 @ 1;
		        height: 30;
		        sprite: ((Form extent: 20 @ 40 depth: 32) fillColor: Color red);
		        yourself.
	map addEntity: unit.
	element := IsoMapElement new
		           map: map;
		           yourself
]

{ #category : 'tests' }
IsoSpriteTest >> testMoveSpriteMatchesRebuild [

	element selectEntity: unit.
	element moveSelectedEntityTo: 2 @ 2.
	element selectEntity: nil.
	self assert: unit position equals: 2 @ 2.
	self assert: element asForm bits equals: (IsoMapElement new
		 map: map;
		 yourself) asForm bits
]

{ #category : 'tests' }
IsoSpriteTest >> testPickSprite [

	| area |
	area := element spriteBoundsOf: unit.
	self assert: (element entityAt: area topLeft + (2 @ 2)) equals: unit.
	self assert: (element entityAt: area topLeft - (2 @ 2)) isNil
]

{ #category : 'tests' }
IsoSpriteTest >> testShippedSpritesDecode [

	{
		IsoSprites alien.
		IsoSprites gem.
		IsoSprites mine } do: [ :each |
			self assert: each extent equals: 128 @ 128.
			self assert: (each colorAt: 0 @ 0) isTransparent.
			self deny: (each colorAt: 64 @ 64) isTransparent ]
]

{ #category : 'tests' }
IsoSpriteTest >> testSpriteIsDrawnScaledInItsBounds [

	| area form |
	area := element spriteBoundsOf: unit.
	form := element asForm.
	self assert: (form colorAt: area center rounded) equals: Color red.
	self assert: (form colorAt: (area bottomRight - (3 @ 3)) rounded) equals: Color red.
	self deny: (form colorAt: (area bottomRight + (3 @ 3)) rounded) equals: Color red
]

{ #category : 'tests' }
IsoSpriteTest >> testSpriteKeepsProportionsAndStandsOnItsCell [

	| area foot |
	area := element spriteBoundsOf: unit.
	foot := (element topOfCell: 1 @ 1) inject: 0 @ 0 into: [ :sum :each | sum + (each / 4) ].
	self assert: area extent equals: 15 @ 30.
	self assert: area bottomCenter equals: foot
]
