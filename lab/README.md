# Unkernel NixOS lab prototype

Source prototype using Go Unkernel. Historical Linux NixOS/Docker/Compose,
restart and editor measurements are recorded in the validation document; the
packaged Go launcher has its own validation status there. See
[validation status](VALIDATION.md) before
preparing a student handout. Windows, macOS, and the 8 GB laptop target have
not been validated.

## Start a prepared bundle

Install Node.js 24 or newer, desktop VS Code, and its Remote-SSH extension.
Remote-SSH also needs your operating system's OpenSSH client. Students receive
an extracted, host-specific bundle with `assets/` and `runtime.json`; they do not build NixOS or install Docker
on the host. These commands work in PowerShell and ordinary terminal shells:

```text
cd "path to extracted lab"
node launcher.mjs
```

Wait for **Lab ready**. The launcher reserves host loopback ports 2222, 8080,
and 5080, and refuses startup if any is occupied. It uses 3072 MiB of guest
memory and defaults to one guest CPU through Go Unkernel. The first run creates
a sparse disk with a 16 GiB logical capacity. Actual disk use grows with your
files and images.

### Connect VS Code

In local VS Code settings, set `remote.SSH.configFile` to the absolute path of
the generated `instances/default/ssh_config`. With `--instance PATH`, use that
directory's `ssh_config`. Run **Remote-SSH: Connect to Host…**, choose
`unkernel-lab`, then open `/home/student/lab`.

Allow several minutes for the first connection to download and start the guest's
VS Code server. The fresh standalone Go bundle's Linux test used Remote-SSH
defaults and completed the editor/terminal check in about two minutes. Startup
can briefly report an unresponsive extension host; detailed timings and
remaining platform limits are in [validation status](VALIDATION.md).
Later connections reuse the server on the persistent disk.

Install the recommended **Python** and **Pylance** extensions from the Extensions
panel into **SSH: unkernel-lab**. Use VS Code's normal Marketplace installation;
students do not install extensions through Nix. Extensions already installed
locally may offer **Install in SSH: unkernel-lab**. The guest supplies the runtime
libraries; extensions containing native executables must support Linux ARM64.
The fresh Go bundle's remote extension-pack installation took about 3 minutes
28 seconds with the stack already running. Imports, definition and completion
passed about seven minutes after the first editor launch, including server
setup, installation and initial analysis. Allow setup to finish before judging
language-tooling readiness; see [validation status](VALIDATION.md) for conditions.

For editor imports and completion, create the project's Python environment in
the remote integrated terminal:

```text
cd /home/student/lab
UV_PROJECT_ENVIRONMENT=/home/student/lab/.venv uv sync --project app --locked --no-python-downloads
```

Run **Python: Select Interpreter** and select the recommended project `.venv`,
`/home/student/lab/.venv/bin/python`. If VS Code reports **An Invalid Python
interpreter is selected**, use that notification's **Select Python Interpreter**
button and select this same environment, then allow Pylance analysis to finish.
The fresh Linux test encountered this warning despite successful automatic
discovery; explicit selection cleared it and the language-feature checks passed.
This editor environment is separate from the application's container environment;
Compose installs the same locked dependencies during its image build.
Keep `.venv` in the project root, outside `app/`, so the container's source
reload watcher does not scan the editor's installed packages.

In the remote integrated terminal:

```text
cd /home/student/lab
docker compose up --build -d
docker compose ps
```

Open:

- Application: <http://127.0.0.1:8080>
- API docs: <http://127.0.0.1:8080/docs>
- OpenObserve: <http://127.0.0.1:5080>

Save a message in the application. In OpenObserve, sign in with
`ZO_ROOT_USER_EMAIL` and `ZO_ROOT_USER_PASSWORD` from the guest project's
`.env` file. Select organization `default` and stream `lab`, then search the
last 15 minutes for `record.created`. Check `docker compose logs app` for
delivery diagnostics. A failed log delivery leaves the database write intact.

Edit `app/main.py` in VS Code; the application reloads. PostgreSQL and
OpenObserve use named volumes, and PostgreSQL has no published port.

The Compose example uses ordinary bridge networking and service DNS. Its
pinned image indexes include ARM64 and AMD64 variants, so it can also be
tested on an ordinary Docker host with an instance-local `.env` file.
Its Python lockfile covers Linux ARM64 and x86_64 with Python 3.13.

## Stop and resume

Press Ctrl+C once in the launcher terminal. Wait for **Guest powered off**
before closing it. A second interrupt explicitly forces a stop and can leave
the filesystem needing recovery. Closing a window or killing Node skips the
normal guest shutdown.

Start the same launcher and instance again to retain projects, Docker images,
volumes, credentials, Nix registration, and SSH identity. Linux integration checks
verify saved records/events, image IDs, source edits and unchanged Nix registration
across a clean restart of the final image.
`docker compose down` preserves named volumes; `down -v` deletes their data.

## Instance files and recovery

All mutable state lives in the instance directory:

| File | Purpose |
| --- | --- |
| `data.ext4` | Linux filesystem, project home, Docker data, SSH host keys, root overlay |
| `instance.json` | Public login key and generated demonstration credentials |
| `id_ed25519` | Private student login key, kept only on the host |
| `known_hosts`, `ssh_config` | Verified guest identity and separate SSH configuration |
| `running.lock` | Exclusive launcher ownership |
| `console.log`, `last-run.json` | Diagnostics and Node launcher RSS measurements |

Back up the **whole instance directory after clean shutdown**, preserving
sparse files where possible. Do not share `instance.json` or the private key.

After a crash, first establish that its Node launcher and worker have stopped.
Only then remove a stale `running.lock` and relaunch the same instance. The
launcher does not automatically reclaim locks, replace credentials, or reset
an existing disk. Symlinked or hardlinked data images are refused to prevent
two instance locks protecting the same writable disk.

If the disk is damaged, retain an untouched backup and have the maintainer
inspect a copy with ext4 tools on Linux. Startup never formats an existing
disk. A changed SSH host key is an error to investigate; restore the matching
disk/identity backup before changing `known_hosts`.

For a separate fresh instance:

```text
node launcher.mjs --instance "instances/fresh lab"
```

Only one instance can use the fixed forwarded ports at a time. The previous
directory and disk remain available.

## Maintainers

The source is owned by `./lab` in the umbrella repository. Build the NixOS
image with `nix build --file lab/default.nix bundle` from that repository, then
prepare the native Go runner in a writable copy. See [build and acceptance instructions](maintainer/README.md).
