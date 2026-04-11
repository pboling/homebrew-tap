# Pboling Tap

## How do I install these formulae?

`brew install pboling/tap/<formula>`

Or `brew tap pboling/tap` and then `brew install <formula>`.

Or, in a `brew bundle` `Brewfile`:

```ruby
tap "pboling/tap"
brew "<formula>"
```

## Formulae

| Formula | Description |
| --- | --- |
| `littlesnitch` | Open-source demo runner for Little Snitch for Linux |

### littlesnitch

`littlesnitch` in this tap installs the **open-source demo runner CLI** from
[`obdev/littlesnitch-linux`](https://github.com/obdev/littlesnitch-linux), **not**
the full proprietary desktop GUI app distributed on the vendor download page.

That means:

- it does **not** create an applications-menu entry or desktop launcher
- it is intended to be run from a terminal
- it usually must be run as `root` so it can load and attach eBPF programs

Typical usage:

```sh
sudo littlesnitch
```

Optional argument:

```sh
sudo littlesnitch --cgroup-path /sys/fs/cgroup
```

Requirements:

- Linux with eBPF and BTF support
- a kernel version supported by upstream `littlesnitch-linux`

Kernel compatibility note:

- upstream currently documents support for Linux **6.12 through 6.19.0**
- newer **6.19.x** kernels may reject the eBPF program during verifier checks
- for example, a system on `6.19.7` can build and launch the CLI but still fail at
  runtime with a verifier error such as `BPF program is too large`

## Documentation

`brew help`, `man brew` or check [Homebrew's documentation](https://docs.brew.sh).
