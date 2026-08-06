# Requirements

## Core player experience

The player climbs a vertical 2D stage while continuously bouncing on a pogo stick.

The game should create tension through lost height rather than conventional health or lives.

## Functional requirements

### Movement

- The player automatically rebounds after contacting a valid surface.
- The player cannot walk normally.
- The player cannot manually trigger a standard jump.
- The player can influence horizontal direction by tilting left or right.
- Horizontal control should remain available in the air, but should become harder to use effectively at high speed.

### Rebound

- Normal landings should produce a mostly predictable bounce.
- Higher downward velocity should increase rebound strength.
- Rebound strength must not fully restore the height lost during a fall.
- Initial tuning target: a large fall may recover roughly 40–50% of the lost height before collisions and steering losses.
- High-energy rebounds should be harder to control than normal rebounds.

### Collision and stage interaction

- Floors, walls, slopes, ceilings, and overhangs affect movement physically.
- Hitting ceilings or overhangs can reduce or redirect upward momentum.
- Stage shapes may intentionally prevent easy recovery from large falls.
- The prototype should include at least one rat-guard-like overhang that kills upward momentum.

### Failure

- No HP system is required for the prototype.
- Falling to a lower section is the main penalty.
- The player should usually remain in control during a fall and have opportunities to recover onto lower platforms.

## Non-functional requirements

- Controls must be understandable without a tutorial longer than a few seconds.
- The movement system should be deterministic enough to learn while retaining physical variation from different landings.
- Physics values must be easy to tune during development.
- The prototype should run smoothly on a typical desktop PC.

## Prototype completion criteria

The first playable prototype should contain:

- One controllable pogo character placeholder
- Left/right input
- Automatic rebounds
- Velocity-dependent rebound
- Reduced controllability during high-energy movement
- Floors, walls, slopes, ceilings, and overhangs
- A short vertical test course
- A camera that follows vertical progress
