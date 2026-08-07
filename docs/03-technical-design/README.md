# Technical Design

## Engine

Godot, using a 2D project.

## Prototype architecture

Keep the first implementation intentionally small.

Suggested scene structure:

```text
Main
├─ Level
│  ├─ StaticBody2D / TileMap-based stage geometry
│  └─ TestCourse
├─ Player
│  ├─ Physics body
│  ├─ Collision shape
│  └─ Placeholder visuals
└─ Camera2D
```

The exact node types may change after the first movement experiment.

## Player responsibilities

The player controller should own:

- Reading left/right input
- Applying tilt or horizontal influence
- Tracking vertical velocity before landing
- Calculating rebound strength
- Applying rebound impulse or velocity
- Reducing steering authority at high speed

## Tunable parameters

Keep movement constants exported/configurable so iteration does not require rewriting logic.

Initial parameters should include at least:

- Gravity
- Normal rebound strength
- Maximum rebound strength
- Fall-to-rebound conversion ratio
- Horizontal steering strength
- High-speed steering reduction
- Maximum horizontal speed if required
- Maximum downward speed if required for stability

## Rebound model

The first prototype should favor a readable model over perfect real-world spring simulation.

Conceptually:

```text
rebound_strength = normal_bounce + fall_energy_component
```

The fall-energy component should be capped so that a long fall cannot recover its full lost height.

Target behavior, not a fixed implementation formula:

- Small fall -> approximately normal bounce
- Medium fall -> noticeably stronger bounce
- Large fall -> strong but capped bounce
- Greater speed -> harder steering

## Collision model

The prototype must support collision with:

- Horizontal floors
- Vertical walls
- Slopes
- Ceilings
- Overhangs

Surface normals may be used later to redirect rebound force, but the first implementation may simplify this if necessary to validate the core feel quickly.

## Camera

Use a vertical-following 2D camera.

The camera should make falling readable. Avoid instantly snapping downward in a way that hides the amount of progress being lost.

Camera tuning is part of the game feel and should remain adjustable.

## Development priority

1. Basic gravity and collision
2. Automatic bounce
3. Left/right control
4. Velocity-dependent rebound
5. High-speed control reduction
6. Test geometry
7. Camera feel
8. Only then improve visuals

## コーディング規約

- コード内のコメントは原則として日本語で記述する。
- コメントでは処理をそのまま言い換えるのではなく、実装の意図、ゲームデザイン上の理由、調整時の注意点を説明する。
- 識別子、Godot API名、一般的な技術用語は、可読性を損なう無理な日本語化を行わない。
- Godot 4.7で警告をエラーとして扱っても通るよう、型を明示し、警告のないGDScriptを維持する。

## Prototype principle

Do not overengineer architecture before the movement is proven fun. The prototype exists to validate feel, not to establish the final production codebase.
