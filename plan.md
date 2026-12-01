# NixOS course lab — remaining work

## Objective

Give students the same VS Code Remote-SSH workflow on a local VM or a remote
VM assigned by IT. A fresh VM provides the tools and a persistent student home.
Students clone each exercise repo inside the VM and use Docker Compose to run
and stop its services.

The classroom reference is an x86-64 NixOS 26.11 beta guest with 2 vCPUs,
4 GiB RAM, rootless Docker and per-clone NoCloud provisioning. The full local
Compose exercise and desktop language checks passed in separate trials on
the beta image. The combined Compose and desktop workflow used the earlier
26.05 image. [Classroom validation](classroom-vm/VALIDATION.md)

Roomette (formerly Go Unkernel) and Unkernel are future targets. Their work
remains paused until the user explicitly resumes it. Preserve the runtimes,
pins and retained instances. [Laptop validation](lab/VALIDATION.md)

## Remaining work

### Reusable VM and clone-first exercises

1. Extract a common NixOS module for the student account, SSH, Git, Docker
   Compose, and VS Code Remote-SSH support. Use the stock-kernel profile for
   local QEMU and conventional managed or existing VMs. Use the department's
   image format and provisioning mechanism for the managed deployment. When
   Roomette and Unkernel work resumes, reuse the module with their ARM64 boot,
   storage, and Docker/BuildKit settings.
2. Build a clean VM with student SSH access and persistent storage. Exercise
   files arrive only through the student's Git clone. Remove the bundled
   exercise and starter-copy logic from classroom `lab-init` and, when laptop
   work resumes, from the laptop image and provisioning. Readiness checks
   should verify SSH and that the student can use Docker before cloning.
3. Put the Python code, Compose file, editor settings and any project setup
   script in each exercise repo. Where a lab needs credentials, its setup
   generates them in a local `.env` and preserves existing values on reruns.
   The first exercise runs the application, PostgreSQL and OpenObserve. Later
   repos can define their own services and ports.
4. Have each exercise publish its own high ports on VM loopback. Give local
   launchers a single host-loopback forward for SSH. Students use `docker compose ps`
   and forward the exercise's published ports through the VS Code Ports panel.
   Give concurrently running labs distinct Compose project names and
   nonconflicting published ports.
5. Keep the default checkout and Docker data on the VM's Linux disk. Assess
   optional host-folder sharing for local file imports after the clone-first
   workflow passes. Test VirtioFS on supported QEMU hosts and 9P with the
   Unkernel NixOS guest when that work resumes. SSH file copy works as an
   alternative for local and remote VMs.

### Acceptance test

1. Start a fresh VM and connect through desktop VS Code Remote-SSH. Verify
   that the image ships without exercise files, then clone the first exercise
   from the remote terminal, run its setup, and start it with
   `docker compose up --build -d`.
2. Forward ports 8080 and 5080 for this exercise. Create a record through the
   app and find the matching `record.created` event in OpenObserve. Run
   `docker compose down`, start the stack again, and verify that the record
   and event persist. Reboot and verify SSH, the checkout, and both volumes.
3. Clone and run a second exercise with a different published port. Reach
   it from the same VS Code connection using the same VM image and firewall
   settings. Run this test on fresh QEMU and department VMs first. Repeat
   it independently on Roomette and Unkernel when their work resumes.

### Department pilot

1. Confirm the department's hypervisor, image format, provisioning interface,
   private network, VM access lifecycle and course dates with IT.
2. Choose a NixOS release supported through the course term. Verify the
   2-vCPU, 4-GiB image and provisioning on the target platform, including
   DNS and outbound access to the course repos, container registries,
   Python dependencies, and desktop editor downloads.
3. Measure CPU, memory, disk and network demand during a small concurrent
   first-use pilot with Compose and desktop VS Code. Compare the standard and
   preloaded images and verify an upgrade of the managed desktop, its server
   and the catalog-pinned extensions.

Use dedicated test disks and preserve existing instances and GC roots. Keep
checkpoints local, preserving externally staged changes and the existing
Unkernel gitlink change. Publishing, fleet rollout and student-bundle acceptance
require separate authorization.
