# plane

An infinite plane in space as a value.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/plane", branch: "main")`
- `.product(name: "Plane", package: "plane")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Plane` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Plane

- `Plane` (struct)
- `Plane.Error` (enum)
- `Plane.Junction` (enum)
- `Plane.Meeting` (enum)
- `Plane.Position` (enum)
- `Plane.Side` (enum)
- `Plane.Split` (struct)
