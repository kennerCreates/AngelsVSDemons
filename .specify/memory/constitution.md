<!--
  ============================================================
  SYNC IMPACT REPORT
  ============================================================
  Version change: (template) -> 1.0.0
  Bump rationale: MAJOR — initial ratification of all
  governance principles for the AngelsVSDemons RTS engine.

  Added principles:
    1. Frame Budget Sovereignty
    2. Manager-Centric Architecture
    3. Batch Rendering Discipline
    4. Temporal Load Distribution
    5. GDScript Performance Discipline
    6. Flow-Field Navigation
    7. Object Pooling & Memory Contiguity
    8. Level-of-Detail Scaling
    9. Observability & Stress Testing
   10. Code Reuse Mandate
   11. Signal Conventions
   12. Fail-Loud Development & Testability

  Added sections:
    - Performance Validation Gates
    - Development Workflow

  Removed sections: (none — first version)

  Templates reviewed:
    .specify/templates/plan-template.md        — ✅ compatible
      (Constitution Check section is dynamically populated)
    .specify/templates/spec-template.md         — ✅ compatible
      (Generic acceptance-scenario structure; no conflicts)
    .specify/templates/tasks-template.md        — ✅ compatible
      (Phase structure accommodates performance-gated tasks)
    .specify/templates/checklist-template.md    — ✅ compatible
    .specify/templates/agent-file-template.md   — ✅ compatible

  Follow-up TODOs: (none)
  ============================================================
-->

# AngelsVSDemons Constitution

## Core Principles

### I. Frame Budget Sovereignty

The 16.6 ms frame window (60 FPS) is an unbreakable constraint.
All architectural decisions MUST align with sustaining **400+
active units** at a consistent 60 FPS.

- Every proposed feature MUST be evaluated for its O(n) complexity
  relative to the unit count.
- Solutions approaching **O(n^2)** without spatial partitioning
  are **strictly prohibited**.
- The AI MUST proactively identify "Node-heavy" patterns and
  propose "Data-heavy" alternatives.

### II. Manager-Centric Architecture

To bypass SceneTree overhead, the engine MUST adhere to a
Manager-Centric architecture.

- Individual units MUST NOT exist as independent `_process` or
  `_physics_process` callers. A centralized manager iterates
  unit data each frame.
- Logic MUST interface directly with `RenderingServer` and
  `PhysicsServer` via **RIDs** (Resource IDs) to minimize
  high-level object management overhead.
- Unit states (position, health, velocity) MUST be stored in
  **contiguous arrays** (typed `PackedArrays` where possible)
  to maximize CPU cache efficiency.

### III. Batch Rendering Discipline

Visual fidelity MUST never compromise the unit-count ceiling.

- All units of a similar type MUST be rendered using
  `MultiMeshInstance`. Single-draw-call rendering is the default.
- Use **Vertex Animation Textures (VAT)** or simple shader-based
  transforms to animate massed troops.
- `AnimationPlayer` and `Skeleton3D` nodes are **forbidden** for
  massed-unit rendering. Reserve them only for hero/boss entities
  where individual fidelity is justified.

### IV. Temporal Load Distribution

Computational loads MUST be distributed across time and space.

- AI perception and complex pathfinding recalculations MUST be
  staggered. **No more than 25%** of the total unit population
  may update high-cost logic in a single frame.
- Proximity checks (combat range, avoidance) MUST use a
  **Grid-based or QuadTree** spatial index. Global loops through
  the unit list for neighbor detection are **forbidden**.
- Utilize the `NavigationServer` for avoidance, but favor
  flow-field pathfinding for massive group movements to reduce
  individual path-calculation costs.

### V. GDScript Performance Discipline

GDScript is the primary language but MUST be used with "C-like"
discipline in performance-critical paths.

- **Cache references** and use local variables within loops to
  minimize dictionary/property lookups.
- Heavy lifting (e.g., long-distance pathfinding, map generation)
  MUST be offloaded to `WorkerThreadPool` to keep the main
  thread fluid.
- When iterating over all units, **contiguous arrays** MUST be
  preferred over hash maps.
- **Static typing** MUST be the default for all GDScript files.

### VI. Flow-Field Navigation

Traditional A* pathfinding for 400+ agents is a CPU bottleneck
and MUST NOT be the primary navigation strategy.

- The engine MUST calculate a single **Integration Field** for a
  destination. Units sample the vector at their current grid
  coordinates, turning O(n) pathfinding into an **O(1) lookup**
  per unit.
- Local avoidance (steering) MUST be handled by
  `NavigationServer` agents or simple boids-based separation to
  prevent overlapping without expensive physics calculations.
- Selected units MUST execute commands as **cohesive groups**,
  not as individual operations.

### VII. Object Pooling & Memory Contiguity

Efficient memory access is critical for preventing frame stutters
caused by garbage-collection spikes.

- The `queue_free()` / `instantiate()` cycle is **explicitly
  forbidden** during active gameplay.
- All units and projectiles MUST be pre-allocated in a **Pool**
  and toggled via visibility/data state.
- Use `PackedVector2Array`, `PackedInt32Array`, and other packed
  types for unit data. These store data contiguously in memory,
  significantly increasing mass-iteration throughput.

### VIII. Level-of-Detail Scaling

The complexity of a unit's logic MUST be inversely proportional
to its relevance to the player.

- Units off-screen or far from the camera MUST transition to
  **Low-Frequency Updates** (e.g., updating logic every 30
  frames instead of every frame).
- Transition from `MultiMesh` high-poly models to simplified
  **imposters or sprites** as units recede from the camera view.

### IX. Observability & Stress Testing

Performance cannot be optimized if it is not measured.

- Every major system (Combat, Pathfinding, Rendering) MUST
  provide a toggleable **Frame-Time Cost** overlay.
- A **Stress Test** scene configuration MUST exist, capable of
  spawning **2x the target unit count (800 units)** to identify
  the breaking point of any new implementation.
- Before finalizing any logic implementation, the developer MUST
  provide a **Performance Forecast** outlining how the solution
  handles a **4x increase** in unit density.

### X. Code Reuse Mandate

- Existing functions MUST be searched before creating new ones.
  Code duplication is **prohibited**.
- When a pattern appears more than once, it MUST be extracted
  into a shared utility or manager method.

### XI. Signal Conventions

- Signals MUST be named in **past tense** describing what already
  happened (e.g., `unit_hit`, `enemy_destroyed`), not what should
  happen.
- Signals are **preferred** over direct method calls when
  crossing domain boundaries (e.g., Combat -> UI, AI -> Audio).

### XII. Fail-Loud Development & Testability

- Errors MUST fail loudly during development. Silent swallowing
  of errors is forbidden.
- Logging MUST be clear, concise, and actionable — every log
  line MUST indicate the system, severity, and remediation hint.
- Gameplay logic MUST be written so it can be reasoned about and
  **tested without requiring the Godot scene tree**.

## Performance Validation Gates

Every feature and system MUST pass the following gates before
it is considered complete:

| Gate | Requirement |
|------|-------------|
| **Complexity Audit** | Documented O(n) analysis for the unit-count dimension. O(n^2) without spatial partitioning fails the gate. |
| **Frame Budget Proof** | Demonstrated via profiler that the feature stays within its allocated portion of the 16.6 ms budget at 400 units. |
| **Stress Test** | Passes the 800-unit stress test scene without dropping below 60 FPS on the reference hardware. |
| **Performance Forecast** | Written forecast for 4x unit density (1600 units) with identified bottlenecks and mitigation plan. |
| **Memory Audit** | No runtime `instantiate()` or `queue_free()` calls during active gameplay. Pool usage verified. |
| **Rendering Audit** | Draw-call count verified via `MultiMesh` batching. No per-unit `AnimationPlayer` or `Skeleton3D` for massed troops. |

## Development Workflow

### Feature Evaluation

1. **Constitution Check** — every new feature proposal MUST be
   evaluated against all 12 principles above before design work
   begins. Non-compliant designs are rejected.
2. **Performance Forecast** — the implementer MUST provide an
   upfront forecast before writing production code.
3. **Implementation** — code is written following the principles.
4. **Validation** — the feature MUST pass all Performance
   Validation Gates (see above).
5. **Review** — code review verifies principle compliance.

### Coding Standards

- **Static typing** is mandatory in all GDScript files.
- **Hot-loop discipline**: no dictionary lookups, no property
  chains, cache all references in local variables.
- **Threading**: CPU-heavy work offloaded to `WorkerThreadPool`.
- **Signals**: past-tense, cross-domain only.
- **Error handling**: assert + push_error in dev; graceful
  degradation in release builds.

## Governance

This constitution is the supreme authority for all architectural
and implementation decisions in the AngelsVSDemons project. It
supersedes informal conventions, ad-hoc decisions, and
conflicting documentation.

### Amendment Procedure

1. Propose the change with a rationale referencing specific
   principle numbers.
2. Document the impact on existing systems.
3. Update this constitution file, increment the version, and
   update `LAST_AMENDED_DATE`.
4. Run the consistency propagation checklist across all
   `.specify/templates/` files.

### Versioning Policy

- **MAJOR**: Principle removal, redefinition, or backward-
  incompatible governance change.
- **MINOR**: New principle added or existing guidance materially
  expanded.
- **PATCH**: Clarifications, wording fixes, non-semantic
  refinements.

### Compliance Review

- All code reviews MUST verify compliance with this constitution.
- Violations MUST be documented in the Complexity Tracking table
  of the relevant `plan.md` with explicit justification.
- Unjustified violations are grounds for rejection.

**Version**: 1.0.0 | **Ratified**: 2026-02-08 | **Last Amended**: 2026-02-08
