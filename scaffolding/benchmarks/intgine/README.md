# Intgine comparison fixtures

The [standalone .NET and pure Tower comparison](standalone/README.md) runs
fixed-point spring simulation, raw-state checks and native library interop.
It has no Unity package dependencies.

The [standalone prediction comparison](prediction/README.md) measures
Graph and Fast repair against fresh .NET state. It includes guest dispatches,
retained history, and the diagnostics from rejected input-length changes.

The [first live Unity/Tower ECS pair](entity_iteration/README.md) records
the pinned Editor, package lock, Windows checksums and native samples.
Other reference fixtures cover the [packet codec](packet_codec/README.md)
and [prefab hierarchy](prefab/README.md).

## Public workload sources

The comparison uses revision
`5f77d4d2ac20d9367506e2ec49bd5618cd21756c` of Unity's samples.
The repository declares the Unity Companion License for Unity-dependent
projects. These references identify the operations being compared. The packet
format and its two implementations were written for this comparison.
[Upstream license](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/LICENSE.md)

| Public example | Work represented in the comparison |
| --- | --- |
| [BoidSystem](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/EntitiesSamples/Assets/Boids/Scripts/BoidSystem.cs) | Query positions, bucket agents into cells, merge cell data, then schedule dependent work. The deterministic broadphase fixture needs a stable ordering of candidate IDs. |
| [HelloCube](https://github.com/Unity-Technologies/EntityComponentSystemSamples/tree/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/Dots101/Entities101/Assets/HelloCube) | Compare chunk and entity iteration, prefab instantiation, reparenting and enableable components. Validate references and query membership after each structural edit. |
| [Linear dashpot](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/PhysicsSamples/Assets/9.%20Modify/Scripts/LinearDashpotBehaviour.cs) and [joints](https://github.com/Unity-Technologies/EntityComponentSystemSamples/tree/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/PhysicsSamples/Assets/8.%20Joints%20and%20Motors) | Read connected bodies and transforms, compute paired impulses and account for a shared body. Freeze integer rules in the paired fixture. |
| [Entities.Graphics entity creation](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/GraphicsSamples/HDRPSamples/Assets/SampleScenes/4.%20API%20Examples/EntityCreation/TestEntityCreationAPI.cs) | Populate transforms and mesh bounds on spawned entities. Compare transformed bounds and visible IDs against a known view volume. |

The pinned EntitiesSamples metadata identifies Editor 6000.2.10f1
(d3d30d158480), Burst 1.8.25, Entities 1.4.3, Collections 2.6.3,
Mathematics 1.3.2 and Entities.Graphics 1.4.16. Record a different authorized
installation under its own editor and lock identity if used.
[Project version](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/EntitiesSamples/ProjectSettings/ProjectVersion.txt)
· [Package lock](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/EntitiesSamples/Packages/packages-lock.json)
