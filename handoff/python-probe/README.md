# Remote Python tooling probes

Maintainer workspace extensions for a dedicated test VM. These are not student
extensions. The language probe passed on the Go Unkernel experiment on
2026-11-30 Moscow / Nov 29 UTC with Python 2026.10.0 and Pylance 2026.4.1.
The hover probe was added after the user reported a tooltip stuck at Loading;
its three requests subsequently returned real signatures/documentation.
This does not establish responsive first-use behavior or validate the Node lab.

Package with Python's standard library, then copy the VSIX into the guest:

```sh
python3 handoff/python-probe/package.py .scratch/python-probe.vsix
python3 handoff/python-probe/package.py .scratch/hover-probe.vsix --hover
```

Install using the connected remote Extensions panel's **Install from VSIX**,
or the matching guest VS Code Server's `bin/code-server --install-extension`.
The latter was used for the maintainer helpers in the passing session.
Python/Pylance themselves were installed through VS Code's normal Marketplace
command, with signature verification enabled.

The Python probe requires `/home/student/lab/.run-python-probe` before activation
and runs only for `/home/student/lab`. It checks automatic selection of
`/home/student/lab/.venv/bin/python`, native dependency imports, definition of
`psycopg.AsyncConnection` into `.venv`, and completion including `AsyncClient`.
Its report is `.python-probe-report.json` in the project. It removes its trigger
on success. A new trigger alone does not rerun this already activated extension.

The hover probe runs on activation, or through **Unkernel Lab: Check Hover**.
Creating/touching `/home/student/lab/.run-hover-probe` also retries it without
reloading the editor. Concurrent retries are ignored. It records effective
editor hover settings and timed, nonempty hover content for `database`,
`httpx.AsyncClient`, and `psycopg.AsyncConnection` in `.hover-probe-report.json`.
It does not claim the tooltip was displayed on screen; the user separately
confirmed that in the initial passing session. Each request has a 120 s deadline.

Preserve each report before rerunning. Require a new `startedAt`, `passed: true`,
and the asserted observations. An installed extension or a started report alone
is not a language-feature pass. Raw evidence lives under `.scratch/evidence/`;
never include instance credentials, `.env`, or private keys in diagnostic bundles.
