"
I describe how to load IsoTiles, a small isometric tile rendering system built on Bloc, with Metacello.

I declare the `IsoTiles` package, which needs Bloc, and the `IsoTiles-Tests` package, which needs `IsoTiles`.

## Examples

```
Metacello new
	baseline: 'IsoTiles';
	repository: 'github://ducasse/isotiles:master/src';
	load
```

## Design Rationale

- Bloc is pinned to the tag `v3.2.0`, the version the code was written and tested against, so loads are reproducible.
- Groups: `Core` loads `IsoTiles` alone, `Tests` adds the tests, and `default` loads both.

## Usage

1. Metacello finds me by name when it is sent `baseline: 'IsoTiles'`.
2. It sends me `baseline:` to read the spec, then loads the packages in dependency order.
"
Class {
	#name : 'BaselineOfIsoTiles',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfIsoTiles',
	#package : 'BaselineOfIsoTiles'
}

{ #category : 'baselines' }
BaselineOfIsoTiles >> baseline: spec [

	<baseline>
	spec for: #common do: [
		self bloc: spec.
		spec
			package: 'IsoTiles' with: [ spec requires: #( 'Bloc' ) ];
			package: 'IsoTiles-Tests' with: [ spec requires: #( 'IsoTiles' ) ].
		spec
			group: 'Core' with: #( 'IsoTiles' );
			group: 'Tests' with: #( 'IsoTiles-Tests' );
			group: 'default' with: #( 'Core' 'Tests' ) ]
]

{ #category : 'dependencies' }
BaselineOfIsoTiles >> bloc: spec [

	spec baseline: 'Bloc' with: [ spec repository: 'github://pharo-graphics/Bloc:v3.2.0/src' ]
]
