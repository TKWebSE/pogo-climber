# Decision Log

This document records important design decisions so later implementation changes can be compared against the original intent.

## 2026-08-07 — 2D instead of full 3D

**Decision:** Build the prototype as a 2D game.

**Reason:** The core idea depends on extremely simple controls. Full 3D would introduce depth movement and camera control, weakening the left/right-only concept and making failures harder to read.

A 2.5D visual treatment may be considered later without changing the 2D gameplay model.

## 2026-08-07 — Pogo stick as the core motif

**Decision:** Use continuous pogo bouncing as the central movement mechanic.

**Reason:** The motif directly explains why the player cannot simply stand still or perform ordinary movement. The movement constraint and the visual identity reinforce each other.

## 2026-08-07 — Left/right-only controls

**Decision:** The first prototype uses only left and right directional input.

**Reason:** The design goal is low input complexity with high mastery depth. Jump timing is deliberately removed from the player's control.

## 2026-08-07 — Landing automatically causes another bounce

**Decision:** Valid landings immediately continue the bounce cycle.

**Reason:** Continuous motion distinguishes the game from charge-and-release jumping games and keeps the player making decisions even after mistakes.

## 2026-08-07 — Falling is the damage system

**Decision:** Do not add HP or conventional fall damage to the prototype.

**Reason:** Lost altitude already represents meaningful lost progress. Additional health punishment would distract from the climbing loop.

## 2026-08-07 — Large falls create stronger but dangerous rebounds

**Decision:** Falling from greater height increases rebound energy, while high-energy movement becomes harder to control.

**Reason:** A fall should remain interactive rather than becoming a passive reset. However, the rebound must not make falling harmless.

Initial target: ideal rebound recovery of roughly 40–50% of lost height, subject to tuning.

## 2026-08-07 — Stage geometry can destroy rebound energy

**Decision:** Use ceilings, overhangs, slopes, narrow shafts, and rat-guard-like structures to limit easy recovery.

**Reason:** The stage should interact with the movement system directly. Excessive rebound energy can become a liability rather than a universal advantage.

## Open decisions

- Exact normal bounce height
- Exact rebound conversion formula
- Degree of air control
- How strongly control is reduced at high speed
- Whether character rotation itself is simulated or visually represented
- Camera lag and fall presentation
- Final character design
- Final world setting and title
