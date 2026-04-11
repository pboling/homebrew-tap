class Littlesnitch < Formula
  desc "Open-source demo runner for Little Snitch for Linux"
  homepage "https://github.com/obdev/littlesnitch-linux"
  url "https://github.com/obdev/littlesnitch-linux/archive/refs/tags/releases/1.0.0.tar.gz"
  sha256 "b568a8292c9269d6baf76a01bf81d2d0a8f43cc64069bc4da761a72b5f0cf9bd"
  license "GPL-2.0-only"

  depends_on "llvm" => :build
  depends_on "rustup" => :build
  depends_on :linux

  def install
    ENV.delete("RUSTUP_TOOLCHAIN")
    ENV["CARGO_HOME"] = buildpath/".cargo-home"
    ENV["RUSTUP_HOME"] = buildpath/".rustup-home"
    ENV["LIBCLANG_PATH"] = Formula["llvm"].opt_lib/"lib"
    ENV["CC"] = Formula["llvm"].opt_bin/"clang"
    ENV["CXX"] = Formula["llvm"].opt_bin/"clang++"
    ENV.prepend_path "PATH", Formula["llvm"].opt_bin
    ENV.prepend_path "PATH", buildpath/".cargo-home/bin"

    cargo_home = Pathname(ENV["CARGO_HOME"])
    cargo_home.mkpath
    (cargo_home/"bin").mkpath

    rustup = Formula["rustup"].opt_bin/"rustup-init"
    system rustup, "-y", "--no-modify-path", "--default-toolchain", "stable", "--profile", "minimal"

    rustup_bin = cargo_home/"bin/rustup"
    %w[cargo rustc rustdoc rustfmt].each do |tool|
      ln_sf rustup_bin, cargo_home/"bin/#{tool}"
    end

    system rustup_bin, "toolchain", "install", "nightly", "--component", "rust-src"
    system cargo_home/"bin/cargo", "install", "bpf-linker", "--root", cargo_home
    system cargo_home/"bin/cargo", "build", "--release"

    libexec.install "target/release/demo-runner"
    pkgshare.install "blocked_hosts.txt", "blocked_domains.txt"

    (bin/"littlesnitch").write <<~SH
      #!/bin/bash
      cd "#{pkgshare}" || exit 1
      exec "#{libexec}/demo-runner" "$@"
    SH
    chmod 0755, bin/"littlesnitch"
  end

  def caveats
    <<~EOS
      littlesnitch needs Linux with eBPF support and usually must be run as root:
        sudo #{opt_bin}/littlesnitch
    EOS
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/littlesnitch --help")
  end
end
