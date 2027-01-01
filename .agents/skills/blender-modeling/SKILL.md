---
name: blender-modeling
description: "Build or refine Scream Beam Simulator Blender meshes, silhouettes, topology, UVs, pivots and export copies. Use for offline geometry authoring and round-trip checks."
---

# Blender Modeling

Use the relevant section of [Visual and Audio Development](../../../docs/VISUAL_AUDIO.md) for shared direction and [Art Review](../../../docs/ART_REVIEW.md) for acceptance checks.

Block out the silhouette beside an avatar, then check the front, side and three-quarter views at play distance. Save the editable source before applying transforms or modifiers. Use bevels, inset panels and UV seams where lighting will reveal them.

For the rigid bosses, read the [generator](../../../tools/bosses/fidelity.py) before running it in a disposable copy. It writes generated files. Preserve part names, pivot groups, Roblox Y-up and forward −Z. The open panel descriptions feed native wedges. A portable mesh needs closed rims, positive volume and outward winding.

Check the export copy for reflected scale, loose vertices, repeated faces, collapsed UV triangles and missing materials. Reimport locally and compare orientation, name, dimensions and triangle count per part. Keep Studio acceptance open until the running model is inspected. Do not upload.
