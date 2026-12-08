# Course lab VMs

Students connect to a VM with desktop VS Code Remote-SSH, clone the assigned
exercise repository inside the guest, and run its services with Docker Compose.

- [Course VMs](vms/README.md) covers SSH access, local QEMU/KVM and Node
  Unkernel, and department-provided guests.
- [Observability smoke workload](exercises/observability/README.md) checks
  that a guest can build and run a representative Docker Compose stack and
  forward its service ports through VS Code.
- [Plan](plan.md), [progress](progress.md), and [testing](testing.md) track
  acceptance criteria, test evidence, and how to reproduce the checks.

The course distributes assigned lab exercises through separate repositories.
