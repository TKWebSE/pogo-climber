# Testing

## Prototype testing goal

Testing is focused first on whether the movement is understandable, learnable, and fun rather than on exhaustive automated coverage.

## Manual playtest checklist

### Basic control

- Player bounces automatically after landing.
- Left input consistently influences movement left.
- Right input consistently influences movement right.
- No jump input is required.

### Normal bounce

- Normal bounce height is reasonably consistent.
- Repeated bouncing does not unexpectedly gain unlimited energy.
- Repeated bouncing does not gradually lose all energy unless intentionally designed.

### Falling

- A larger fall creates a stronger rebound.
- The rebound does not normally restore all lost height.
- Initial target behavior is roughly 40–50% recovery under ideal conditions.
- High-energy rebounds are noticeably harder to control.
- Falling remains interactive; the player can still attempt recoveries.

### Stage geometry

- Walls redirect or stop movement predictably.
- Slopes influence trajectory.
- Ceilings remove upward momentum.
- Overhang / rat-guard geometry prevents trivial recovery from below.
- Narrow spaces do not produce uncontrollable physics explosions.

### Camera

- Vertical climbing is easy to read.
- Major falls visibly communicate lost progress.
- The camera does not hide upcoming platforms unnecessarily.

## Feel questions

After each playtest, answer:

1. Did I understand why I missed the landing?
2. Did the miss feel caused by my input rather than randomness?
3. Did I have meaningful control during the fall?
4. Was the stronger rebound exciting or merely annoying?
5. Could I imagine becoming significantly better with practice?
6. Did I want to try the failed section again immediately?

## Balance notes to record

During tuning, record at least:

- Normal jump height
- Typical horizontal travel per jump
- Large-fall rebound height
- Approximate recovery percentage
- Steering strength at normal speed
- Steering strength at high speed
- Common causes of accidental large falls

## Automated tests

Automated tests are optional for the first movement prototype. Add them when movement formulas stabilize, especially for:

- Rebound clamping
- Fall-to-rebound conversion
- Speed-based steering reduction
- Parameter boundary conditions

The first milestone is fun and reproducible movement, not maximum test coverage.
