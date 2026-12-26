# Fixed-point contacts and sweeps

Use these modules with Tower's `library` directory alone. The shape queries
take caller-owned values and write a single result. They need no world,
component registration or game assets. All positions, angles in radians and
fractions use signed Q32.32 values. One unit is `FixedQ32Unit` in raw storage.

Save this entry next to the `library` directory. It casts a point from
(-3, 0) to (1, 0) against a box with half extents (1, 1). The point reaches
the left face halfway through the segment.

```tower
import tower;
import library.intgine.math.fixed_q32;
import library.intgine.math.fixed_vec2;
import library.intgine.physics.circle_rectangle;
import library.intgine.physics.swept_contacts;
import library.intgine.physics.swept_rectangle;

var one = fixed_q32_from_int(1);
var box: OrientedRectangle = {
    half_width: one, half_height: one, axes: rectangle_axes(default), ..default
};
var start: FixedVec2 = {x: fixed_q32_from_int(-3), ..default};
var delta: FixedVec2 = {x: fixed_q32_from_int(4), ..default};
var hit: SweepHit;
if !swept_rectangle_contact(&box, start, delta, &hit) ||
    hit.fraction.raw != FixedQ32Unit / 2 ||
    hit.normal.x.raw != -FixedQ32Unit || hit.normal.y.raw != 0 {
    trap("unexpected sweep", 1);
}
print(hit.fraction.raw);
```

| Module under `library.intgine.physics` | Contract |
| --- | --- |
| `circle_contact` | `fixed_circle_contact` returns a normal from the right circle toward the left and a penetration depth. Coincident centers use positive X. A miss clears the result. |
| `circle_rectangle` | Cache `rectangle_axes` while the rotation is unchanged. `circle_rectangle_contact` takes a circle center and radius. Set `push_on_thin_axis` to choose the shorter rectangle axis for separation. |
| `swept_contacts` | `fixed_sweep_circle` takes a start relative to the circle, a unit direction, the segment length and the radius. This module defines `SweepHit` for both shapes. |
| `swept_rectangle` | `swept_rectangle_contact` takes the start and the complete displacement. Test the returned boolean before using the normal. A miss can retain the entry fraction from clipping. |
| `sweep_broadphase`, `sweep_query` | Build ordered groups in a `SweepGroupOwner`. Queries borrow the columns. Call `dispose_sweep_group` after the last reader finishes. |

The two rectangle ABI modules expose `intgine_circle_rectangle_v1` and
`intgine_swept_rectangle_v1`. The first takes the output length in **words**,
the second in **bytes**. The `collision_world` adapter still imports the
standalone simulation's collider, query, component and transform modules.

The [contact fixture](../../../benchmarks/intgine/crude_port/rectangle_contact_check.tower)
checks circle normals and miss handling, 4,860 circle–rectangle cases and
15,309 segments against circles and rectangles. It compares typed results
with both rectangle ABIs and checks the reference trace digests.
