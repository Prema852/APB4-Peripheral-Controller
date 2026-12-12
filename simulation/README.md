# Simulation Flow

This directory is the simulator-facing entry point for the APB4 framework.
RTL source ownership remains under `rtl/`; UVM source ownership, harnesses,
testlists, and UVM filelists remain under `uvm/`.

## Build families

The Makefile accepts exactly five values for `BUILD`:

| Build | RTL filelist | Expected UVM top |
| --- | --- | --- |
| `adapter` | `sim/rtl_adapter.f` | `adapter_tb_top` |
| `interconnect` | `sim/rtl_interconnect.f` | `interconnect_tb_top` |
| `gpio` | `sim/rtl_gpio.f` | `gpio_tb_top` |
| `timer` | `sim/rtl_timer.f` | `timer_tb_top` |
| `subsystem` | `sim/rtl_subsystem.f` | `subsystem_tb_top` |

## Current-state workflow

RTL-only compilation is available while the UVM environment is being built:

```sh
make -C sim rtl-compile BUILD=subsystem
```

The UVM targets intentionally perform a preflight check. Until the selected
`uvm/filelists/<build>_tb.f` and `uvm/harness/<build>/<top>.sv` are implemented,
they stop with an actionable scaffold message instead of invoking the compiler
with stale paths.

Once a harness is implemented:

```sh
make -C sim compile BUILD=adapter
make -C sim run BUILD=adapter TEST=adapter_smoke_test SEED=1
make -C sim gui BUILD=gpio TEST=gpio_smoke_test SEED=42
make -C sim regress BUILD=timer TESTLIST=uvm/testlists/smoke.list
```

Set `ENABLE_COVERAGE=1` to enable Questa code/functional coverage collection.
Use `VLOG_DEFINES`, `VSIM_PARAMS`, and `PLUSARGS` for harness-specific parameter
and runtime overrides. `make -C sim info BUILD=<build>` prints the resolved
configuration.

Generated libraries, logs, waves, UCDB files, and reports are placed below
`/tmp/apb4-ip-framework-questa-<uid>/<build>` by default. Override
`RUNTIME_DIR` only with a path on a native filesystem.

The flow has no DPI-C dependency. Reference models for Release 1 are expected
to be parameter-safe SystemVerilog components under `uvm/models/`.
