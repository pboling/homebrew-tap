class Littlesnitch < Formula
  desc "Open-source Little Snitch for Linux demo runner CLI"
  homepage "https://github.com/obdev/littlesnitch-linux"
  url "https://github.com/obdev/littlesnitch-linux/archive/refs/tags/releases/1.0.0.tar.gz"
  sha256 "b568a8292c9269d6baf76a01bf81d2d0a8f43cc64069bc4da761a72b5f0cf9bd"
  license "GPL-2.0-only"

  depends_on "llvm" => :build
  depends_on "rustup" => :build
  depends_on :linux

  def install
    home = buildpath/".home"
    home.mkpath
    ENV["HOME"] = home
    ENV.delete("RUSTUP_TOOLCHAIN")
    ENV.delete("RUSTFLAGS")
    ENV.delete("CARGO_BUILD_RUSTFLAGS")
    ENV.delete("CARGO_ENCODED_RUSTFLAGS")
    ENV["CARGO_HOME"] = buildpath/".cargo-home"
    ENV["RUSTUP_HOME"] = buildpath/".rustup-home"
    ENV["LIBCLANG_PATH"] = Formula["llvm"].opt_lib
    ENV["CC"] = Formula["llvm"].opt_bin/"clang"
    ENV["CXX"] = Formula["llvm"].opt_bin/"clang++"

    cargo_home = Pathname(ENV["CARGO_HOME"])
    cargo_home.mkpath
    (cargo_home/"bin").mkpath
    (buildpath/".cargo").mkpath

    config = buildpath/".cargo/config.toml"
    config_content = config.exist? ? config.read : +""
    config_content << <<~EOS

      [target.bpfel-unknown-none]
      rustflags = ["-C", "target-cpu=generic"]
    EOS
    config.atomic_write(config_content)

    build_env = [
      "env", "-i",
      "HOME=#{home}",
      "PATH=#{[
        cargo_home/"bin",
        Formula["llvm"].opt_bin,
        Formula["rustup"].opt_bin,
        "/usr/bin",
        "/bin",
        "/usr/sbin",
        "/sbin",
      ].join(":")}",
      "CARGO_HOME=#{cargo_home}",
      "RUSTUP_HOME=#{ENV["RUSTUP_HOME"]}",
      "LIBCLANG_PATH=#{Formula["llvm"].opt_lib}",
      "CC=#{Formula["llvm"].opt_bin/"clang"}",
      "CXX=#{Formula["llvm"].opt_bin/"clang++"}",
      "RUSTFLAGS=",
      "CARGO_BUILD_RUSTFLAGS=",
      "CARGO_ENCODED_RUSTFLAGS=",
      "RUSTUP_INIT_SKIP_PATH_CHECK=yes"
    ]

    rustup = Formula["rustup"].opt_bin/"rustup-init"
    system(*build_env, rustup, "-y", "--no-modify-path", "--default-toolchain", "stable", "--profile", "minimal")

    rustup_bin = cargo_home/"bin/rustup"
    %w[cargo rustc rustdoc rustfmt].each do |tool|
      ln_sf rustup_bin, cargo_home/"bin/#{tool}"
    end

    system(*build_env, rustup_bin, "toolchain", "install", "nightly", "--component", "rust-src")
    system(*build_env, cargo_home/"bin/cargo", "install", "bpf-linker", "--root", cargo_home)
    system(*build_env, cargo_home/"bin/cargo", "build", "--release")

    libexec.install "target/release/demo-runner"
    pkgshare.install "blocked_hosts.txt", "blocked_domains.txt"

    (bin/"littlesnitch").write <<~SH
      #!/bin/bash

      if [[ "$1" == "--help" || "$1" == "-h" ]]; then
        printf '%s\n' \
          'little snitch for linux (homebrew formula)' \
          '' \
          'This formula installs the open-source demo runner CLI from:' \
          '  https://github.com/obdev/littlesnitch-linux' \
          '' \
          'It does not install the full proprietary desktop GUI app, so no launcher or' \
          'applications-menu entry is created.' \
          '' \
          'Usage:' \
          '  sudo littlesnitch [--cgroup-path PATH]' \
          '' \
          'Options:' \
          '  --cgroup-path PATH   cgroup mount to attach to (default: /sys/fs/cgroup)' \
          '' \
          'Notes:' \
          '  - root privileges are typically required to load and attach the eBPF programs' \
          '  - Linux BTF/eBPF support is required' \
          '  - upstream currently documents support for kernels 6.12 through 6.19.0'
        exit 0
      fi

      if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
        echo "littlesnitch is the open-source demo runner CLI, not the desktop GUI app." >&2
        echo "Run it with root privileges, for example: sudo littlesnitch" >&2
        echo "Use 'littlesnitch --help' for details." >&2
        exit 1
      fi

      cd "#{pkgshare}" || exit 1
      exec "#{libexec}/demo-runner" "$@"
    SH
    chmod 0755, bin/"littlesnitch"
  end

  def caveats
    <<~EOS
      This formula installs the open-source demo runner CLI, not the full GUI app.
      It will not create a desktop launcher or applications-menu entry.

      littlesnitch needs Linux with eBPF/BTF support and usually must be run as root:
        sudo #{opt_bin}/littlesnitch

      Upstream currently documents support for Linux kernels 6.12 through 6.19.0.
      Newer 6.19-series kernels may reject the eBPF program during verification.

      For usage help:
        #{opt_bin}/littlesnitch --help
    EOS
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/littlesnitch --help")
  end
end
