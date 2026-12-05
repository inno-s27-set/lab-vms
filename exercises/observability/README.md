# Observability smoke workload

Use this representative workload to check Docker Compose, the editor's
forwarded ports and data persistence on a course VM. In the VM's VS Code
Remote-SSH terminal, run the following from the root of the `lab-vms`
checkout. Setup creates `.env` with private local credentials and installs
the locked Python environment in `.venv`. Reruns keep existing credentials.

```sh
cd exercises/observability
nix develop
python3 setup.py
docker compose up --build -d
docker compose ps
```

The development shell provides Python 3.13 and uv from the exercise's locked
nixpkgs. The app image picks a patch release from the same uv series, which is
set in [pyproject.toml](app/pyproject.toml). The first run downloads the
development tools, container images and Python dependencies.
Use **Python: Select Interpreter** to choose `.venv` if VS Code asks. Forward
VM ports **8080** and **5080** in the VS Code **Ports** panel and use the local
addresses shown there.

- Open the app on port 8080. Enter a message, select **Save record**, and
  note the record number.
- Open OpenObserve on port 5080 and sign in with the `ZO_ROOT_USER_EMAIL`
  and `ZO_ROOT_USER_PASSWORD` values in `.env`. Search the `lab` stream for the
  `record.created` event with that `record_id`.

Run `docker compose down` to stop the workload and keep its data. Start it
again with `docker compose up -d`. Services left running restart after a VM
reboot. `docker compose down -v` deletes the PostgreSQL and OpenObserve volumes.
