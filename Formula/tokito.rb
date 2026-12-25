# Source-of-truth Homebrew formula for the Tokito desktop schematic studio.
#
# Release automation proposes version/checksum changes through a protected PR.

class Tokito < Formula
  desc "AI-assisted desktop schematic studio"
  homepage "https://tokito.dev"
  url "https://github.com/TokitoAI/homebrew-tokito/releases/download/v0.0.27/tokito-v0.0.27-macos-universal.tar.gz"
  sha256 "8ba079b4ae7a899e40cae365161e07eb4510863cf096435070e7d25ce1b51702"
  license "MIT"

  def install
    bin.install "tokito"
    pkgshare.install "assets" if Dir.exist?("assets")
  end

  test do
    assert_match "tokito", shell_output("#{bin}/tokito --version")
  end
end
