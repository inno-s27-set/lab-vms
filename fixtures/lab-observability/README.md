# Observability lab

This directory is the checked-in copy of the observability lab repository
that students clone into a course VM. The stack exercises Docker Compose,
the editor's forwarded ports and data persistence. In a student VM, run
these steps from the root of the lab checkout. To check a guest from this
`lab-vms` checkout, run them from this directory instead. Setup creates
`.env` with private local credentials and installs the locked Python
environment in `.venv`. Reruns keep existing credentials.

```sh
cd fixtures/lab-observability
nix develop
python3 setup.py
docker compose up --build -d
docker compose ps
```

The development shell provides Python 3.13 and uv from the lab's locked
nixpkgs. The app image build installs that same exact uv version, which is
pinned in [pyproject.toml](app/pyproject.toml); the flake asserts the two
match. The first run downloads the development tools, container images and
Python dependencies.
Use **Python: Select Interpreter** to choose `.venv` if VS Code asks. Forward
VM ports **8080** and **5080** in the VS Code **Ports** panel and use the local
addresses shown there.

- Open the app on port 8080. Enter a message, select **Save record**, and
  note the record number.
- Open OpenObserve on port 5080 and sign in with the `ZO_ROOT_USER_EMAIL`
  and `ZO_ROOT_USER_PASSWORD` values in `.env`. Search the `lab` stream for the
  `record.created` event with that `record_id`.

Run `docker compose down` to stop the lab and keep its data. Start it
again with `docker compose up -d`. Services left running restart after a VM
reboot. `docker compose down -v` deletes the PostgreSQL and OpenObserve volumes.
