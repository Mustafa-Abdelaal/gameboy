# Honkai: Star Rail effect shaders (game/battle/hsr_fx)

Godot versions of the materials in Star Rail's effect exports, so an effect can be rebuilt from
its material JSON. Test scene: `hsr_fx_test.tscn` (real textures and material values). Capture:
`tools/screenshot.sh docs/art/captures/g47-shaders.png res://game/battle/hsr_fx/hsr_fx_test.tscn 30 --skipdraw=0`.

## Which shader for which material
The exports have no shader names. A material is identified by `m_Shader.m_PathID`; the tag is
the word in the material's own name.

| `m_Shader.m_PathID` | Name tag | File |
|---|---|---|
| -7177827563780441733 | OneChannel | `hsr_glow.gdshader` |
| -916889048668827583 | (UI glow, Saber) | `hsr_glow.gdshader` |
| 9086191363200066882 | ThreeChannel / TreeChannel | `hsr_three_channel.gdshader` |
| -3494824149496273039 | UVMove | `hsr_scroll.gdshader` |
| -4939514610481348347 | Trail | `hsr_scroll.gdshader` (`_DisStep` ignored) |
| 8634887232238805329 | Dissolve / DissolveSwirl | `hsr_dissolve.gdshader` |
| 3852794670122777858 | DissolveM (mesh, rim light) | `hsr_dissolve_mesh.gdshader` |
| -4364840117981464287 | Distortion | `hsr_distortion.gdshader` |
| -6700967416328277911 | Decal (ground) | `hsr_decal.gdshader` |
| 5389794853801970043 | splash with matcap and normal (Saber) | `hsr_splash.gdshader` |

Not written (Saber, one material each): vertex-animation particles `6235185820979328478` (the
`_VertexAniTex` format is unknown; `hsr_glow` draws it without the movement), water surface
`6674324742168583147`, ground terrain `-8532498466798109049`, `Trail_299`
`-2214994596917143007` (no textures, unknown).

## Setting a material
- Uniforms starting with `_` are the Star Rail property names: copy `m_Floats` and `m_Colors`
  as they are (colours as `Vector4`, no colour-space change). A texture `_X` goes in `_X`, with
  its `m_Scale` and `m_Offset` in `_X_ST` as (scale x, scale y, offset x, offset y).
- A texture whose name contains `Clamp`: set `hsr_main_clamp` / `hsr_mask_clamp`.
- Uniforms starting with `hsr_` are ours: `hsr_billboard` (particles), `hsr_intensity`,
  `hsr_dissolve_from_life` (dissolve over particle age), `hsr_fresnel_power`,
  `hsr_distortion_scale`.
- Plain meshes: the instance uniforms `hsr_tint` and `hsr_dissolve` stand in for Unity's vertex
  colour and custom data. Particles use their own `COLOR`.
- Distortion materials: set `render_priority = -1`. Godot's screen copy holds only the solid
  scene, so other effects are not bent and would be painted over.
- `hsr_decal` is a flat quad, not a projected decal.

## Guesses, to check against the real game
- `_MainSpeed`: xy scroll, z brightness. `_NoiseSpeed`: xy scroll, z distortion strength.
  `_MaskSpeed`: xy scroll. The w parts are not read. `_SmoothStep.x`: dissolve edge softness.
- `_MainChannel`: the chosen channel times the texture's alpha is the shape. `_MainTex` is read
  as sRGB, masks and noise raw.
- `hsr_fresnel_power` 3 and `hsr_distortion_scale` 0.1 are tuned by eye.
- Ignored: `_CustomUV`, `_CustomData`, `_CL`..`_CL4`, `_SoftNear`, `_SoftFar`, `_SoftZClip`
  (no soft particles), `_MeshUV2`, `_VertexAlpha`, `_DECALMASK`, `_DECALNOISE`, `_NoiseSwitch`,
  `_NoiseMask`, `_ZWrite`, `_RenderingMode`, `_OffsetColor`, `_Fresnel2`, and the colour
  grading of distortion materials (`_Distortion` 0 draws nothing).
