# A built Roomette bundle also carries the shared guest source.
if builtins.pathExists ../unkernel then ../unkernel else ../../../vms/unkernel
