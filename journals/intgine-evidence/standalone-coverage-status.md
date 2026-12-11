# Standalone Intgine coverage

**Estimated completion of a verified engine replacement is 10–15%, with low confidence.** The native Tower library has working pieces of the simulation, physics and gameplay. A complete Tower match still needs to drive its own inputs, systems, contacts and ordered events. Temporal corrections, a complete Unity ABI run and whole-match performance remain open.

The pinned standalone C# build consumes 118 production files and 23,275 physical lines at `5dee413fc366e7fd30d2958c08d57198a05d19e8`. Sixteen files have no Release instrumentation points. Their declarations, packing, initialization and registration are included in the port’s scope.

| Original production code | 76 paired Tower fixture groups | Original primitive and default combined suites | Reached by both |
| --- | ---: | ---: | ---: |
| 8,831 line points | 5,346 (60.5%) | 6,824 (77.3%) | 4,765 |
| 5,183 branch outcomes | 2,947 (56.9%) | 3,897 (75.2%) | 2,579 |
| 1,429 instrumentable methods | 815 (57.0%) | 1,013 (70.9%) | 725 |

Paired reach includes C# setup performed before each Tower comparison. The original suites alone covered another 2,059 line points and 1,318 branches. Both collections missed 1,497 line points and 956 branches. Of the 102 files with line instrumentation, 28 had all of their line points reached, 62 had partial reach and 12 had none. Bot behavior, the bridge, navigation baking, runtime setup, collision and 3D vector math contain the largest gaps by uncovered line points. [Exact intersections](standalone-original-vs-76-paired.tsv) · [Coverage by production file](standalone-76-paired-files.tsv)

Ten original 3v3 matches and 34 targeted tests supplied 101,754 actual pickup calls and 661 ordered events. The Tower handler matched each call, including all 76 bytes of each effect. Physics and match progression in those recordings ran in C#. [Item acquisition](item-pickup-results.md) · [Ordered contacts](player-contacts-results.md) · [ECS entity and component toggles](entity-enable-results.md) · [Packed bridge getter](pickup-data-results.md) · [Sparse entity allocation](authored-slots-results.md)

The moving-platform fixtures cover support selection, hierarchy transforms, rider carry, inherited point velocity and debug drawing. They reach all 60 instrumentable lines and 58 branch outcomes of the standalone moving-platform type. [Moving platforms](moving-platform-results.md)

On Metro, Tower independently sampled the authored animation tracks and matched 47,460 local and 47,460 world transforms over 6,780 frames, followed by 162,720 matching support queries. The reference clock, lifecycle and target-binding comparisons include a further 8,100 observed runner transitions. [Animation runner and level results](animation-runner-results.md)

The general typed component preview matched 1,320 C# outputs byte for byte and reproduced the same Metro transforms and support selections. Those Metro results cover the same inputs as the preceding paragraph and count once. [Animation property comparisons](animation-property-results.md)

The packed animation reader now consumes the complete original immutable libraries for those levels. It matched all 455,307 observation bytes and drove the same simulation checks directly from the borrowed sample bytes. [Source assets, bounds checks and timings](animation-asset-results.md)

The ordered ECS update now drives the same Metro scenarios. Across all animation comparisons the original AnimationSystem reached 121/121 line points and 138/139 branches. The remaining branch is the value writer’s unsupported interpolation fallback. [Ordered playback, references and enablement](animation-playback-results.md)

The geometry comparison added 68 reached original line points, 32 branch outcomes and 14 methods. The full run exercised every original branch of axis and plane projection and the two closest-point routines. [3D segment projections and division](vector-projection-results.md)

The bot construction fixture compares roster initialization, roster selection and initial controller state. The packed Release trace matched all 405,016 bytes. Tower also matched which of 72 observed player spawns received a bot and the initial controller parameters on all 24 bot spawns. Navigation decisions, full match progression and event ordering across the complete port still need end-to-end comparison. [Bot construction and shared-world evidence](bot-construction-results.md)

Normalization of 9,275 vectors matched the original in 3,357,550 observed bytes, including 27,825 aliased output cases. The bot targeting queries matched 360 target selections across 60 sampled frames of four original matches. The reference selected a live candidate in 180 of these queries. The C# engine supplied entity poses. [Normalization](normalization-results.md) · [Target selection](bot-targets-results.md)

The standalone navigation visibility file now has paired coverage of every executable line and branch. Across eight levels the Tower ABI matched all 122,880 generated segment queries. In four longer 3v3 matches, the original engine used the Tower result for every actual visibility decision. The 9,600 ticks produced 12,200 queries and identical observed player positions, generations and ordered event records. [Navigation visibility and live calls](navigation-visibility-results.md)

Nearby-objective selection matched the original on 21,120 range and visibility lookups across 580 sampled game frames. This includes 372 positive identities and their generations. [Nearby objective results](nearby-objectives-results.md)

Four original matches also ran their 12,516 bot steering calls through a Tower shared library. Their player-position and ordered-event traces matched the stock simulation at every tick. [Path following](bot-steering-results.md)

Four matches consumed all 46,496 Tower sight, steering and wall decisions together and matched the full stock observation trace. [Wall decisions and whole-match costs](bot-walls-results.md)

Nearby-player selection ran inside four matches. It returned the same 21,780 identities as C# and preserved the original tick observations. A separate sampled comparison exercised 63,360 lookups on the exact runtime navigation mesh. [Retained targets, performance and verification](nearby-enemy-results.md)

All 21,780 live aim decisions and their retained bot state matched the C# implementation across four games. The independent fixture also reached every executable line and branch in the original prediction method. [Bot aim prediction](bot-aim-results.md)

The 64th group tested four 3D interpolation operations on 4,268 inputs. The 65th compared the packed local input bridge on 4,672 updates. Instantiating the real C# runtime to call its public bridge also reached initialization code. Of the 262 additional original line points from that fixture, 16 belong to the seven bridge accessors exercised directly. [Interpolation results](vector-interpolation-results.md) · [Bridge method reach](local-input-source-reach.tsv)

The local-input port also supplied the actual human inputs in two mixed 3v3 matches. Their input, player and ordered-event traces agreed through 4,800 ticks. [Input bridge and exhaustive float comparison](local-input-results.md)

The 66th group tested network clock synchronization against the real .NET assembly and the same pinned source with its monotonic counter held under test control. The unmodified assembly reached 114 of the clock's 125 executable lines, 56 of 72 branches and all nine methods. The full project totals above use the unmodified assembly. The frozen run reached 121 clock lines and 68 branches. [Clock results](clock-sync-results.md)

The 67th group reproduced and fixed a reserved-mode filter discrepancy. The original assemblies and Tower agreed on 1,408 level configurations across all eleven match modes. The group exercised every executable line and branch in GameModeSelector.cs, FilterDefinition.cs and LevelModes.cs. [Level selection and manifest filters](level-selection-results.md)

For 15,309 segments the Tower circle and oriented rectangle routines matched all three original swept-shape methods across their 44 executable line points and 38 branch outcomes. The rectangle ABI was also exercised inside two full matches. [Swept contact results and timing](swept-shapes-results.md)

The ordered swept-point selector chose 880 hits across the same two matches. A further 72 authored cases exercised ghost collision masks and reciprocal contacts with a dynamic rectangle. Combined with the original swept-point tests, these cases exercised every line and branch in the original 79-line swept-point driver. [Selection and publication](swept-query-results.md) · [Boundary-case coverage](sweep-policy-driver-reach.json)

The 71st group compared ECS swept-world updates with the original standalone assembly, including a moving parent and two outcomes for ordered reciprocal contacts after an enable edit. Its original-source reach adds 67 executable line points and 20 branch outcomes across collision, components and transforms. In a separate two-match run, Tower rebuilt 410,628 shape rows and selected every swept contact while C# drove the world. [Swept world](sweep-broadphase-results.md)

The 72nd group exercised repeated changes to static-group membership, moving parents and the complete paths of swept points. All six diagnostics agreed byte for byte over 768 updates. The new cases reached 104 additional executable C# line points, 35 branch outcomes and ten methods across the original program and its setup. [Static groups](static-sweep-bounds-results.md)

The 73rd group compared the combined swept and discrete collision update, including sorted contact publication, rotated parents, door and static separation and the six-contact limit. In two live matches the original applied Tower's collision outputs for all 4,800 ticks. The pure engine still needs to drive a complete match and its other systems. [Collision step and live results](collision-step-results.md)

The 74th group compared ghost circle filters across three generations and every combination of Player, Owner and Projectile presence. Tower matched all 4,608 four-mask results and the two-match state and ordered-event stream after moving both circle and swept-projectile policies into Tower. The standalone C# game still owns the match. [Gameplay collision comparison](ghost-circle-results.md)

The 75th group compares fixed-point quaternion composition, direction rotation, normalization and interpolation with the original math assembly, including signed-limit and sub-unit inputs. It adds 37 original line points, 11 branch outcomes and 13 instrumentable methods to the prior fixture union. [Quaternion comparison](quaternion-results.md)

The expanded quaternion comparison checks the original storage layout, indexed writes, equality, hashing and scalar arithmetic. A 76th group exercises axis-angle construction, quaternion logarithms and angular velocity. Together they add 71 original line points, 38 branch outcomes and 19 methods to the previous union. All 421,988 observed bytes matched. [Compared cases and timings](rotation-motion-results.md)
