# frozen_string_literal: true

# CopyPaste command-line tool — Homebrew Formula.
#
# Like Casks/copypaste.rb, this file is both the checked-in source of truth and
# the template scripts/release/gen-formula.sh rewrites in place. Seeded with
# 1.0.0 and an all-zero sha256 so an unreleased copy fails closed.
#
# The CLI has no daemon of its own: it talks to the one the CopyPaste app runs.
# The cask links the same tool from the app bundle, so this formula is for an
# app installed from the DMG. If both are installed, whichever linked
# copypaste-cli first keeps the link; both point at the same release's CLI.
#
# The binary is still ad-hoc signed by the release pipeline. That is not
# about Gatekeeper: macOS on Apple Silicon refuses to execute an entirely
# unsigned Mach-O at all, so ad-hoc signing is the floor, not a nicety.

class CopypasteCli < Formula
  desc "Command-line client for the CopyPaste clipboard manager"
  homepage "https://github.com/dmytro-yevs/copypaste"
  version "1.0.0"
  license any_of: ["MIT", "Apache-2.0"]

  # arm64 only, matching the cask and the release pipeline. `on_intel` is
  # deliberately absent rather than pointing at a slice we do not build:
  # an Intel install fails here, with this message, instead of at first run.
  on_macos do
    on_arm do
      url "https://github.com/dmytro-yevs/copypaste/releases/download/v#{version}/copypaste-cli-v#{version}-macos-arm64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
  end

  def install
    bin.install "copypaste-cli"
    bash_completion.install "completions/copypaste-cli.bash" => "copypaste-cli"
    zsh_completion.install "completions/_copypaste-cli"
    fish_completion.install "completions/copypaste-cli.fish"
    man1.install "man/copypaste-cli.1"
  end

  def caveats
    <<~EOS
      copypaste-cli works while the CopyPaste app is running.

      Earlier versions shipped their own daemon. If you started it, stop it:
        brew services stop copypaste-cli
    EOS
  end

  test do
    # Needs no running app: `--version` proves the binary was installed, is
    # executable, and passes the ad-hoc signature check macOS applies on first
    # execution, which is the failure this test guards against.
    assert_match version.to_s, shell_output("#{bin}/copypaste-cli --version")
  end
end
