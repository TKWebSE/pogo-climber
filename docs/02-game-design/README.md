# Game Design

## Core loop

1. Bounce upward automatically.
2. Tilt left or right to influence trajectory.
3. Aim for the next safe landing.
4. Preserve height and momentum.
5. Recover from mistakes before they become major falls.
6. If a major fall occurs, manage the violent rebound and try to save part of the lost progress.

## Controls

### Prototype controls

- **Left Arrow / A**: tilt left
- **Right Arrow / D**: tilt right

No jump button is planned for the first prototype.

## Movement philosophy

The controls should be extremely simple, but the outcome should depend on player skill.

The player is not choosing *when* to jump. Instead, they are continuously managing a body that refuses to stop bouncing.

The challenge comes from:

- Air control
- Landing angle
- Current velocity
- Surface angle
- Rebound energy
- Recovery decisions during a fall

## Normal bounce

A normal landing should create a predictable bounce height that players can learn quickly.

Normal bouncing is the baseline rhythm of the game. It should feel readable rather than random.

## Falling and rebound energy

A large fall should create a larger rebound, but this must not erase the punishment of falling.

Initial design target:

- A long fall may return roughly **40–50%** of the lost vertical distance under ideal conditions.
- Real recovery will often be lower because of ceilings, walls, slopes, bad angles, and steering difficulty.
- More rebound energy means less practical control.

This creates a useful tension:

- Falling is bad because height is lost.
- Falling is not an immediate reset because the player still has a recovery chance.
- Skilled players may sometimes exploit rebound energy for advanced routes or shortcuts.

## High-energy control

Large rebounds should feel dangerous.

Possible prototype approach:

- Reduce horizontal steering authority as total speed increases.
- Preserve enough steering that recovery still feels skill-based.
- Avoid fully randomizing motion.

The exact formula is a tuning decision and is not fixed yet.

## Stage design language

The stage should create challenge primarily through geometry rather than new control mechanics.

### Platforms

Basic landing targets. Width and vertical spacing determine precision requirements.

### Slopes

Convert vertical energy into horizontal movement and can throw the player away from the desired route.

### Walls

Can redirect motion and create recovery opportunities or traps.

### Ceilings

Remove upward momentum from large rebounds.

### Overhangs / rat guards

Structures that extend outward above a climbable route.

Purpose:

- Stop players from simply recovering all lost height through a huge rebound.
- Force lateral positioning before ascending.
- Turn excessive jump energy into a liability.

### Narrow shafts

High rebound energy becomes dangerous because the player can collide repeatedly with the walls or ceiling.

## Failure philosophy

There is no conventional damage system in the prototype.

**Lost altitude is damage.**

The player should often see the places they previously climbed past while falling through them again. This makes the consequence immediately understandable without an HP bar.

## Difficulty philosophy

The game should be difficult because the player has not yet mastered the movement system, not because the game hides information or frequently changes its rules.

Desired feeling:

> "I know what I should have done. I just failed to do it."

## Inspiration boundary

The project takes inspiration from difficult climbing games where player mastery and lost progress create tension. The final game should develop its own movement identity around continuous pogo bouncing rather than reproducing another game's control scheme.
