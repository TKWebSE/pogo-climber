# pogo-climber

A 2D physics-based climbing game prototype built around a pogo stick.

## Concept

The player continuously bounces and can only control their tilt left or right.
There is no normal walking and no manual jump button.

The goal is to climb upward while managing momentum, landing angles, and the increasingly chaotic rebounds caused by long falls.

## Core idea

- 2D vertical climbing game
- Player rides a pogo stick continuously
- Controls are intentionally simple: **Left / Right only**
- Landing immediately causes the next bounce
- Normal jumps are predictable and controllable
- Long falls create larger rebounds and make control harder
- A large fall should recover only part of the lost height, roughly around 40–50% as an initial prototype target
- Stage geometry can kill or redirect rebound energy using ceilings, overhangs, slopes, narrow shafts, and "rat-guard"-like shapes
- Falling is the main punishment; there is no HP system in the prototype

## Prototype goal

The first prototype exists to answer one question:

> Is continuously bouncing with only left/right control fun enough to support a full game?

Visuals, story, and final worldbuilding are deliberately secondary until the movement feels good.

## Technology

- Engine: Godot
- Dimension: 2D
- Language: GDScript (planned)
- Target platform: PC first

## Documents

- [Project overview](docs/00-project/README.md)
- [Requirements](docs/01-requirements/README.md)
- [Game design](docs/02-game-design/README.md)
- [Technical design](docs/03-technical-design/README.md)
- [Testing](docs/04-testing/README.md)
- [Decision log](docs/05-decisions/README.md)

## Status

**Phase: Prototype planning**

The repository currently focuses on defining and validating the core movement system before production work begins.

## License

No open-source license has been granted at this time. All rights are reserved unless stated otherwise.
