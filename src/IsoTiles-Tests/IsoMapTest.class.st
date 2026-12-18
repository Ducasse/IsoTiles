"
I test the terrain and entity model of `IsoMap`, and that `IsoMapElement` builds one child per drawn piece and paints water.
"
Class {
	#name : 'IsoMapTest',
	#superclass : 'TestCase',
	#category : 'IsoTiles-Tests',
	#package : 'IsoTiles-Tests'
}

{ #category : 'tests' }
IsoMapTest >> testArenaHasSixBadgedUnits [

	self assert: (IsoMap instanceArena entities count: [ :each | each hasBadge ]) equals: 6
]

{ #category : 'tests - errors' }
IsoMapTest >> testAtPutOutsideRaisesError [

	self should: [ (IsoMap new extent: 2 @ 2) at: 5 @ 0 put: #water ] raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
IsoMapTest >> testBadgeColorDefaultsToEntityColor [

	| entity |
	entity := IsoEntity new
		          color: Color blue;
		          yourself.
	self assert: entity badgeColor equals: Color blue.
	entity badgeColor: Color orange.
	self assert: entity badgeColor equals: Color orange
]

{ #category : 'tests' }
IsoMapTest >> testCellsDoVisitsBackToFront [

	| cells |
	cells := OrderedCollection new.
	(IsoMap new extent: 3 @ 2) cellsDo: [ :c | cells add: c ].
	self assert: cells size equals: 6.
	self assert: cells first equals: 0 @ 0.
	self assert: cells last equals: 2 @ 1.
	self assert: (cells collect: [ :c | c x + c y ] as: Array) equals: #( 0 1 1 2 2 3 )
]

{ #category : 'tests' }
IsoMapTest >> testDefaultTerrainIsGrass [

	self assert: ((IsoMap new extent: 3 @ 3) at: 1 @ 1) equals: #grass
]

{ #category : 'tests' }
IsoMapTest >> testElementChildCount [
	"Three children per cell column, three faces per entity and one badge per entity that has one."

	| map element |
	map := IsoMap new extent: 3 @ 2.
	map addEntity: (IsoEntity new
		 badgeText: 'A';
		 yourself).
	map addEntity: (IsoEntity new
		 position: 2 @ 1;
		 yourself).
	element := IsoMapElement new
		           map: map;
		           yourself.
	self assert: element childrenCount equals: 6 * 3 + 6 + 1
]

{ #category : 'tests' }
IsoMapTest >> testElementDrawsWater [

	| map element form center |
	map := IsoMap new extent: 2 @ 2.
	map at: 0 @ 0 put: #water.
	element := IsoMapElement new
		           map: map;
		           yourself.
	form := element asForm.
	center := (element projection gridToScreen: 1 / 2 @ (1 / 2)) rounded.
	self assert: (form colorAt: center) blue > (form colorAt: center) green
]

{ #category : 'tests' }
IsoMapTest >> testElementLiftsRaisedCell [
	"A raised cell covers the screen point above its ground diamond, which stays background on a flat map."

	| map element probe |
	map := IsoMap new extent: 2 @ 2.
	map heightAt: 1 @ 1 put: 4.
	element := IsoMapElement new
		           map: map;
		           yourself.
	probe := ((element projection gridToScreen: 3 / 2 @ (3 / 2)) + (element lift: 4)) rounded.
	self assert: (element asForm colorAt: probe) green > 0.5
]

{ #category : 'tests' }
IsoMapTest >> testEntitiesByFrontCellAgreesWithEntitiesAt [

	| index |
	index := IsoMap instanceArena entitiesByFrontCell.
	IsoMap instanceArena in: [ :map |
		map cellsDo: [ :cell | self assert: (index at: cell ifAbsent: [ #(  ) ]) asArray size equals: (map entitiesAt: cell) size ] ].
	self assert: (index values inject: 0 into: [ :sum :each | sum + each size ]) equals: 6
]

{ #category : 'tests' }
IsoMapTest >> testEntitiesInDrawOrder [

	| map near far |
	map := IsoMap new extent: 10 @ 10.
	near := map addEntity: (IsoEntity new
		         position: 6 @ 6;
		         yourself).
	far := map addEntity: (IsoEntity new
		        position: 1 @ 1;
		        yourself).
	self assert: map entitiesInDrawOrder asArray equals: {
		far.
		near }
]

{ #category : 'tests' }
IsoMapTest >> testEntityStandsOnHighestCellOfFootprint [

	| map entity |
	map := IsoMap new extent: 4 @ 4.
	map heightAt: 2 @ 1 put: 5.
	entity := map addEntity: (IsoEntity new
		           position: 1 @ 1;
		           footprint: 2 @ 1;
		           yourself).
	self assert: (map baseHeightOf: entity) equals: 5.
	self assert: (map entitiesAt: 2 @ 1) asArray equals: { entity }
]

{ #category : 'tests' }
IsoMapTest >> testFillClipsToMap [

	| map |
	map := IsoMap new extent: 4 @ 4.
	map fill: (2 @ 2 corner: 9 @ 9) with: #water.
	self assert: (map at: 3 @ 3) equals: #water.
	self assert: (map at: 1 @ 3) equals: #grass.
	self deny: (map includesCell: 4 @ 4)
]

{ #category : 'tests' }
IsoMapTest >> testHeightDefaultsToOneAndRaise [

	| map |
	map := IsoMap new extent: 4 @ 4.
	map raise: (1 @ 1 corner: 2 @ 2) to: 3.
	self assert: (map heightAt: 0 @ 0) equals: 1.
	self assert: (map heightAt: 2 @ 2) equals: 3.
	self assert: map maxHeight equals: 3
]
