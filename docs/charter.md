# Charter

Elnovarix is for developers who want to inspect a language from source rules to machine instructions. The first target is a small reproducible compiler. Success requires identical consecutive compiler builds, deterministic rejection of malformed inputs and matching results across stages. Long-term goals include applications, automation, numerical work, libraries, servers and systems software. Hard real-time guarantees, binary compatibility and production deployment are outside 0.1.

| Workload | Acceptance example | Current result |
|---|---|---|
| Command line | Pipe binary data through echo and compare bytes including NUL | tests/verify.ps1 |
| Numerical | Accumulate squares 1 through 5 and print 55 | examples/squares.eln |
| Files | Copy a temporary file, report denied access and close handles after failure | Proposal only. Requires resource ownership |
| Service | Echo one loopback request with a deadline and a bounded buffer | Proposal only. Requires sockets and cancellation |
| Library | Import a checked sum routine in two clients and reject a private name | The offline package fixture exercises local imports and private functions |

Keep the seed small enough to audit. Require conformance examples for every accepted feature. A backend port earns a support claim only after an independent clean build and native test run.
