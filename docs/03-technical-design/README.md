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

### モチーフ足場

- 足場モチーフは長方形の当たり判定へ絵を重ねるだけにせず、背中、屋根、背びれ、段差などの輪郭を接地面として扱う。
- 描画と衝突判定は同じ輪郭データを参照し、見た目と実際に跳ねる地点を一致させる。
- 接地点の傾きから上向き法線を求め、通常の縦ホップを維持しながら横方向の反発成分を加える。
- 尖った装飾で反発が極端にならないよう、物理計算に使う傾きには上限を設ける。
- モチーフ輪郭を変更した場合も、実効着地幅を使った到達可能性テストと手動クリア確認を行う。

現在のプロトタイプでは学習可能性を優先し、通常足場を次の三種類へ絞る。

- まぐろ: 背びれと丸い胴体の傾きで、横方向へ強く射出する。
- ネコ: 柔らかい背中で横速度を吸収し、次の狙いを立て直す。
- UFO: 中央着地では横速度を消して高く跳ね、外周着地では外側へ放り出す。

モチーフを追加する場合は見た目の違いだけでなく、プレイヤーが予測して利用できる固有の役割を定義する。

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

## ステージ実装手順

ステージの足場を追加、削除、移動した場合は、作業完了前に必ず以下を実施する。

1. 通常ホップで隣接する足場へ届く高さと横距離になっているか確認する。
2. Godotの到達可能性テストを実行し、最下部から最上部まで経路が連続していることを確認する。
3. 実際にゲームをプレイし、スタート地点からゴールまで一度以上クリアする。
4. 安全な復帰地点、ネズミ返し、分岐などで進行不能にならないことを確認する。
5. 到達可能性テストと実プレイのどちらかが失敗した状態では、ステージ変更を完了扱いにしない。

到達可能性テストは次のコマンドで実行する。

```powershell
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://scripts/stage_reachability_test.gd
```

自動テストは足場間の高さと横距離を検証する補助であり、天井への衝突や実際の操作難易度までは保証しない。そのため、実プレイでのクリア確認を省略してはならない。

## Prototype principle

Do not overengineer architecture before the movement is proven fun. The prototype exists to validate feel, not to establish the final production codebase.
