# Responsibility and release policy

Until named maintainers accept responsibility, the project owner decides scope, reviews proposals and coordinates releases. Compiler changes include specification and conformance. Runtime changes include ABI and memory review. Library changes include ownership and error contracts. Tooling changes include CLI fixtures. Documentation tracks runnable examples. Release review checks recovery, provenance, migration and rollback. Security review oversees private reports and disclosure. One person may cover several roles. No team membership is asserted.

Development revisions can change source, artifacts and ABI together. Rebuild all executables after changes. No package or serialized IR compatibility exists. Before a stable major release publish source compatibility, deprecation and migration rules. Reject incompatible native or package versions by default.

A candidate requires a reviewed seed digest, clean independent rebuild, matching stage artifacts, conformance logs, supported platform list, licensing decision, private reporting, reviewed changes and a rollback drill. Preserve prior source, hex, checksums and test results. Restore a known good snapshot and rebuild from its matching seed to roll back. Stable promotion requires candidate review, resolved blockers and explicit approval. No workflow publishes remotely.
