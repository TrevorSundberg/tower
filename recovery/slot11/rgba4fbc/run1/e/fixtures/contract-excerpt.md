# draw-tower-rgba8/v1 on Vulkan

Tower base `a580e70af42e67d5309c4121737fa9e21652a9dd`. The CPU copy and
oracle are at `3dd5f11f`, the backend at `dc3c135a`, and the executable
fixture at `f6b850ab`. This slice belongs to Tower rendering. Draw owns its
C implementation. Its source revision was unavailable to this Tower-only
worker and remains a dependency for a cross-project comparison.

The rendering review verified this synchronous Linux x64 reference on an RTX
3090 with a 20-byte destination span. Draw's C oracle at
`36f61b4b312e41846742985bab4884f99f2c62ed` lends 24 bytes from the same
offset. Both layouts have the same 16 active bytes and the same guarded
32-byte result. The separate 24-byte fixture was verified at rendering
revision `9d4f7286`. These SDK clear callers retain the 20-byte loan.

## Byte layout exercised by this fixture

Clear one 2×2, single-sample, single-layer `R8G8B8A8_UNORM` attachment
with linear values (17/255, 34/255, 51/255, 1). Store the attachment.
There are zero draws. Each row contains two consecutive RGBA texels.

| Caller bytes, inclusive | Expected hex |
| --- | --- |
| 0–3 | a5a5a5a5 |
| 4–11 | 112233ff112233ff |
| 12–15 | a5a5a5a5 |
| 16–23 | 112233ff112233ff |
| 24–31 | a5a5a5a5a5a5a5a5 |
