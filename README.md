# division

Use this package to divide fixed-width integers without trapping: every case where Swift's / and % would trap or lose information comes back as a typed failure.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/division", branch: "main")`
- `.product(name: "Division", package: "division")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Division` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Division

- `Division` (enum)
- `Division.Error` (enum)
- `Division.Signed` (enum)
