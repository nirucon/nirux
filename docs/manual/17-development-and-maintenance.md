# Development and maintenance

This chapter is for whoever develops and releases NIRUX: how a release is
checked before it reaches any machine. Using NIRUX does not need any of it.

## The performance budget

Every NIRUX release has a performance budget. Speed and frugality are
features: a release may not make the desktop slower to start, heavier or
busier when idle without a stated reason. The budget is measured, not
guessed, in a virtual machine the size of a ThinkPad x240, and the numbers of
the last accepted release are kept in the nirux repository in
`tools/perf/baseline.json`.

| Metric | What it is |
|---|---|
| `boot_to_greeter_ms` | From the kernel's start to the first frame of the login screen (NIRU Login) |
| `login_to_wm_ms` | From pressing Enter at the login screen until NIRUWM owns the display |
| `login_to_wallpaper_ms` | From Enter until the wallpaper is drawn |
| `login_to_bar_ms` | From Enter until the first frame of the bar (NIRUBAR) is on the screen |
| `session_pss_mb` | Memory of every process of the signed-in user, 30 s after the bar appeared, counted proportionally (shared libraries split between the processes that use them) |
| `session_rss_mb` | The same as resident memory (shared pages counted in every process); shown, not gated |
| `idle_wakeups_per_s` | How often the user's processes wake up per second over 60 idle seconds (every thread's voluntary and involuntary context switches) |
| `xorg_wakeups_per_s` | The same for the X server, which wakes for the clients that talk to it |
| `all_wakeups_per_s` | Every user-space process of the machine; shown, not gated |
| `launcher_open_ms` | `Super+Shift+P` to the first frame of NIRULAUNCHER (median of three) |
| `panel_open_ms` | `Super+Space` to the first frame of NIRUPANEL (median of three) |

A "first frame" is the moment the window's pixels change on the screen (the X
Damage extension on the root window), not the moment the program says it is
ready. If a measurement had to fall back to the time a window appeared, the
result says so in its notes.

### The test machine

The VM stands in for a ThinkPad x240 (two slow cores, 4 GB):

- 2 virtual CPUs that together get 1.2 cores of the host (a CPU quota with a
  10 ms period, so two busy cores run at about 60 % of an othala core each);
- 4 GiB of memory, a 1366x768 screen, a disk throttled to SATA SSD speed;
- Void Linux installed by niruboot as a laptop (unencrypted, with the NIRUX
  boot look), then the released NIRUX installed on it;
- no network while measuring, so update checks and downloads cannot make one
  run differ from the next.

The base image is built once and kept in `/var/tmp/nirux-perf` on the build
host. Each gate run works on a copy-on-write overlay of it: it installs the
checkout with `nirux install` (with network), boots once to warm up, then
boots three more times and takes the median of each metric. Inside the VM a
small boot service mounts a folder shared by the host and runs the job in it;
the probe (`tools/perf/probe`, Rust) waits for the login screen, types the
test user's password through XTEST, follows the session to its first frames,
lets it settle, measures memory and wakeups, opens the launcher and the panel
(five times each; the fastest counts),
and writes its result to the shared folder. Then the VM powers off.

The install uses the candidate's own release files: `tools/perf/candidate.sh`
packs the installer, manifest, nirux-core and the data archives from the
checkout the way the release workflow does, and the VM is given them in place
of the published release of the same version (unsigned, so the install runs
with `NIRUX_SIGNATURES=warn`). The other suite programs come from their
releases, at the versions the manifest pins.

### When it runs

The VM needs KVM and docker, so it runs on othala, which is on only while the
owner works on it. The gate is therefore a step of a release, not a nightly
job:

    nirurel suite --notes "..." --perf --apply
    nirurel ship nirux --notes "..." --perf --apply

`--perf` measures the nirux checkout as it is (with the pins and uncommitted
changes that go into the release) before anything is changed or pushed. When
a metric is worse than the baseline by more than its tolerance, the release
stops there. When othala cannot be reached, the release stops and says so:
start othala, or release without `--perf`.

From yggdrasil, nirurel copies the checkout to othala
(`/var/tmp/nirux-perf/checkout`) over SSH and runs the gate there; on othala
it runs in place. `NIRUREL_PERF_HOST` names another build host.

### Run it by hand

On othala, in the nirux checkout:

    tools/perf/gate.sh                     measure and compare (10 to 15 min)
    tools/perf/gate.sh --runs 5            more boots for a steadier median
    tools/perf/gate.sh --keep              keep the work folder (logs, screenshots)
    tools/perf/gate.sh --after FILE        run the shell script FILE as root in the VM
                                           after each measurement (diagnostics)
    tools/perf/gate.sh --before FILE       run FILE as root in the VM after the install,
                                           before measuring: try a changed program
                                           (never for a release or a baseline)
    tools/perf/base-image.sh --force       build the base image again (20 to 30 min)

or from any host with nirurel:

    nirurel perf                           the same, on othala
    nirurel perf --host local              on this host

The first run builds the base image. The exit status is 0 when the gate
passed, 1 when a metric regressed and 2 when the measurement could not be
completed (the work folder is then kept, with the VM's serial log, the
install log, the probe's log and a screenshot of the screen at the failure).
Any failure before the comparison (a missing tool, a failed build or copy)
is a 2, never a 1, so `nirurel` does not report it as a regression. When
`/var/tmp/nirux-perf/pw` (the VM's login password) is missing, the gate
builds the base image again before it measures.
Every result is also saved in `/var/tmp/nirux-perf/results/`.

### Reading the result

    metric                     baseline        now      limit  result
    boot_to_greeter_ms             4210       4302     4841.5  ok (+2 %)
    session_pss_mb                188.0      214.0      206.8  REGRESSED (+14 %)

The limit is the baseline plus its tolerance: the larger of a percentage and
an absolute slack, so a tiny number cannot fail on noise. The defaults are
15 % or 500 ms for the time to the login screen, 15 % or 400 ms for the
session's first frames, 20 % or 50 ms for the launcher and the panel, 10 % or
8 MB for memory and 25 % or 2 per second for wakeups. A metric can have its
own `tolerance_pct` and `slack` in `baseline.json`, or `"gate": false` to be
shown but never stop a release.

The result also lists the 20 processes that use the most memory, the
processes that woke most often while idle and, for the user's processes,
the threads that woke: start there when a number grew. `session_windows`
lists every window the session mapped, with its time after Enter.

Two things in the VM differ from a real x240 and are the same in every run:
the compositor draws with Mesa's software renderer (llvmpipe), so picom's
memory and wakeups are higher than on the Intel graphics, and Tailscale is
installed but not signed in.

### Accepting a new baseline

When a release is meant to cost more (a new feature that needs memory, say),
say why in the changelog and store the new numbers:

    nirurel perf --update-baseline         or: tools/perf/gate.sh --update-baseline

then commit `tools/perf/baseline.json` with the release. When a release makes
NIRUX faster or lighter, update the baseline too, so the next release is held
to the better numbers.

## See also

- [Keeping NIRUX up to date](11-updates.md): how releases reach the machines.
- [Troubleshooting](13-troubleshooting.md): status, doctor and logs.
