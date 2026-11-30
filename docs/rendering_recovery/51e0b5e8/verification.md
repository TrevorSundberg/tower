# Public rendering verification on host 4

Assignment 51e0b5e8-7128-4ec3-a559-e17c17fdd76c, 2026-11-29 UTC. The review used the assigned checkout in read-only mode and an exported copy for the verifier, which creates its output directory at startup. No publication or CI job was requested.

## Inputs

| Input | Published or tested identity |
| --- | --- |
| Integration main | aba5973a74dfde35285f7e7d0b51a9379f8732d1 |
| Deployment ref | 1e30beadcaddd42e3249b217f81cfe4dcb7fe8bf |
| Qualified build source | f94cae7bf935cde3be6bd117bc6bb81277f68224 |
| Tested manifest SHA-256 | cc0e4389a3b804f01ccd295bf6ae3e09e0356075354f3e498b8f5fe29cdc2f56 |
| Tested compiler/project.json SHA-256 | 417084fbe1c46165c2ac9468005e06a6cfaf63dc3517a58446975997e5a56e56 |
| Pre-receipt archive SHA-256 from the qualified Git receipt and the prior receiver | 40774d820b9d64ae853083c0ce2853c6c66feb65905bd8d1a96919f0d0b1e173 |

GitHub returned both assigned refs. The extracted Pages files matched all 123 public Git blob IDs and all 121 manifest asset hashes. The published build source is an ancestor of the integration. Raw inputs, checks and copies of the qualified manifest, receipt and editable project accompany this report.

## Public delivery

At 08:33:25 UTC, all three apex JSON requests returned HTTP 200. The receipt identified a580e70af42e67d5309c4121737fa9e21652a9dd and archive faeb2124c5d5b3bb05c7de64a7c72792d42510150cf6cdcd84854696e0657ae6. The manifest SHA-256 was 4fdd7963b57b86a132c630a4c851d95f63d595dac6f11ce0bc87260d4e591256, with 109 assets. The editable project was 16d931c012a861ce662533a063e11121808f37437ef96702da24bb8c92d15e97, with 843 rows. It lacked 12 qualified paths, including backend/spirv_compute.tower and host/driver_spirv.tower. Another 23 rows had changed content. The server reported Last-Modified Thu, 26 Nov 2026 21:55:21 GMT. A fresh query string returned the same bytes. HTTP apex, HTTPS www and the former GitHub Pages site each redirected once with 301 to the HTTPS apex, which returned 200.

GET requests to all 120 publicly served paths in the qualified asset inventory produced 102 matching files, six HTTP 200 responses with different bytes, and 12 HTTP 404 responses. All 108 public responses expected under the older manifest matched that manifest. The six differences were builtins.json, compiler/project.json and the four compiler reactors. The missing URLs comprise seven download/installer paths and five temporal libraries. The manifest's .nojekyll marker was checked in Git only, as in the ordinary verifier. The live static capabilities file advertised llvm, cross and threads. Actual target downloads and compiler execution for this release on hosted desktop and mobile remain unverified.

## Browser and prior evidence

On Node v24.22.3 the unmodified ordinary verifier exited 1 at the deployment-manifest.json digest assertion before entering either viewport. Playwright 1.65.1 and headless Chromium 159.0.8154.6 were available. A launch without the dependency directory initially failed to load libnspr4.so. Supplying the existing worker library path allowed Chromium to launch and close. The worker identification and browser launch receipt are included.

The repository journal records host 12 assignment 69f74be3 at f94cae7b. Its loopback runs passed desktop and emulated Pixel 7, with Graph, Fast and LLVM/Wasm returning 42 on both. Target downloads ran on x64 and emulated AArch64 with outputs 5, 84 and 42. The two edited compiler generations reproduced 25 objects and three reactors. See prior-qualification.md for the journal extract and build details. Host 4 reused these results without rebuilding.

## Actions and Jenkins

Public commit statuses for the integration SHA returned an empty list and aggregate pending. All reported check runs belonged to github-actions. The Pages workflow for the push, 46243055851, completed successfully. Its prepare job skipped artifact upload, its publish job was skipped, and its artifact count was zero. GitHub listed no deployment for the integration SHA. The most recent github-pages deployment in the initial response was 8096627185 at a580e70a, successful on November 26. The checked workflow reads the verified delivery candidate and receipt before enabling upload and publication. The public job API does not expose which early-exit condition fired.

Mach-O execution run 46243055858 succeeded. Hosted ELF execution run 46243055841 failed during apt dependency installation in optimized x64 and raw arm64 jobs, both with exit 100. Its execution job was skipped.

The actual Jenkins result for aba5973a is unknown from the worker's normal public interface. There was no Jenkins target URL or result on the commit. GitHub returned 401 for the configured delivery URL variable and 403 for the prepare job's log. Neither response establishes whether the underlying Jenkins job ran or its result.

## Outcome at 08:44:19 UTC

Hosted acceptance is blocked. The last receipt, manifest and project GETs returned HTTP 200 at 08:44:18 UTC with the same bodies as the first probe, beyond the 600-second cache lifetime and the 08:43 UTC scheduled minute. The latest public Pages workflow visible at that point was still the 08:32 push run. GitHub continued to list a580e70a as the latest github-pages deployment and showed no deployment for the integration SHA. Both Git refs retained the assigned values. With the working Chromium library path, the second ordinary gate exited 1 on exactly the same manifest assertion. The hosted browser output directory is empty because no viewport was reached. Desktop, mobile, target capability exercise and compiler execution on the public release remain open until the site serves the qualified payload.
