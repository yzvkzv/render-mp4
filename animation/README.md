# 2.5D Hybrid Animation Engine

This folder defines the staged migration from the current flat offline illustration renderer to a layered 2.5D pipeline.

## Production principles

- Keep the existing Python + FFmpeg pipeline as the reliable MP4 assembly path.
- Use OpenBone for a reusable character rig: bones, weighted meshes, inverse kinematics, keyframes and animation states.
- Use PixiJS for compositing layered scenes, parallax, particles, water highlights and camera motion.
- Use frame-by-frame or hand-authored key poses for story-critical actions that a rig cannot communicate convincingly.
- Blender is an optional scene/lighting authoring tool, not a mandatory runtime dependency.

## Layer contract

Each scene should eventually provide a manifest with these independently renderable layers:

1. `background_far`: sky, distant hills and distant foliage.
2. `background_mid`: trees, banks and mid-ground environment.
3. `water`: river surface, reflections and ripples.
4. `character_rig`: character artwork plus rig/animation data.
5. `props`: fishing rod, line, bucket and fish.
6. `foreground`: grass, stones and foreground leaves.
7. `fx`: mist, particles, splashes and light effects.

Every layer should declare its depth/parallax factor, anchor, scene visibility and optional motion track. Character identity and proportions must be shared across all scenes.

## Hybrid animation rules

- Rig animation handles idle, breathing, blinking, head turns, arm reach, body lean and walk cycles.
- Key poses / frame-by-frame animation handle casting, line tension, fish bite, pulling, fish jump and bucket interaction.
- Props must be attached to the relevant hand or motion track; the fishing rod must not float independently.
- Water and fish reactions must be timed to story events.
- Camera framing must vary intentionally (wide, medium, close-up), not merely repeat a slow zoom.

## Integration gates

1. OpenBone CLI smoke test passes in CI.
2. A single Raka rig can render idle, cast and pull poses with consistent proportions.
3. PixiJS can composite the rig with at least three independently moving depth layers.
4. A 5–8 second proof scene demonstrates character motion, rod/line response, water ripples and a fish jump.
5. Only after visual inspection passes should the new renderer become the default offline path.

## Current status

The existing offline renderer remains the fallback. This document is the target contract; it does not claim that rigging or true character animation has already been integrated.
