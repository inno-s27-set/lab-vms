# Maintainer session helpers

These are diagnostic snapshots from the Linux lab validation session on
2026-11-29. They contain host-specific repository, Nix store and `/tmp` paths;
review those paths before using them on another machine. They are not part of
the student bundle. Current evidence and active-instance details are in
[progress.md](../progress.md).

| Helper | Purpose / validation status |
| --- | --- |
| `lab-build-arm.sh` | Temporary ARM binfmt registration and Nix build; completed successfully and removed its handler |
| `lab-nixos-probe.mjs` | Separate-disk NixOS boot, readiness and clean shutdown; passed on the earlier built image |
| `lab-container-smoke.sh` | Guest ARM containers, networking and BuildKit; passed |
| `lab-observe-check.py` | Run in the guest project; ingest/search by default, or search an existing marker passed as its argument; both modes passed |
| `lab-stack-check.py` | Guest application, outage and service recovery checks passed; `--capture` and `--restart-check` now pass across the final image update and clean restart |
| `vscode-probe/` | Actual desktop Remote-SSH editing/terminal test extension; initial bounded run did not complete, revised stage reporting and reconnect mode remain drafts |

Python checks run from `/home/student/lab` and read that instance's `.env`.
The stack check creates records, restarts services and appends a source comment.
Use a dedicated test instance. The editor probe also edits the project and
writes a terminal marker. Do not attach a running instance's disk to a second
guest.

Images, credentials, instance state and raw logs are not included here.
