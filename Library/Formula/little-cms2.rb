class LittleCms2 < Formula
  desc "Color management engine supporting ICC profiles"
  homepage "https://www.littlecms.com/"
  url "https://github.com/mm2/Little-CMS/releases/download/lcms2.20/lcms2-2.20.tar.gz"
  sha256 "18ff5504fa9cc8a2b1f3591180d90ead16c8a2ea78e530523b46eab70e1ca6b9"
  license "MIT"

  bottle do
    cellar :any
  end

  depends_on "jpeg"
  depends_on "libtiff"
  depends_on "zlib"

  option :universal

  def install
    ENV.universal_binary if build.universal?

    args = %W[--disable-dependency-tracking --prefix=#{prefix}]

    system "./configure", *args
    system "make", "install"
  end

  test do
    system "#{bin}/jpgicc", test_fixtures("test.jpg"), "out.jpg"
    assert File.exist?("out.jpg")
    system "#{bin}/tificc", test_fixtures("test.tiff"), "out.tiff"
    assert File.exist?("out.tiff")
  end
end
