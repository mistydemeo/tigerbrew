class Sdl2Image < Formula
  desc "Library for loading images as SDL surfaces and textures"
  homepage "https://www.libsdl.org/projects/SDL_image/"
  url "https://www.libsdl.org/projects/SDL_image/release/SDL2_image-2.0.1.tar.gz"
  sha256 "3a3eafbceea5125c04be585373bfd8b3a18f259bd7eae3efc4e6d8e60e0d7f64"
  license "Zlib"

  bottle do
    cellar :any
  end

  # kCGColorSpaceModelIndexed first appeared in Leopard
  patch :p0, :DATA

  option "with-imageio", "Use Apple's Image I/O framework"

  depends_on "pkg-config" => :build
  depends_on "sdl2"
  depends_on "jpeg"    => :recommended if build.without?("imageio")
  depends_on "libpng"  => :recommended if build.without?("imageio")
  depends_on "libtiff" => :recommended if build.without?("imageio")
  depends_on "webp"    => :recommended if build.without?("imageio")

  option :universal

  def install
    ENV.universal_binary if build.universal?
    inreplace "SDL2_image.pc.in", "@prefix@", HOMEBREW_PREFIX

    # Ensure image libraries provided by Tigerbrew are used
    args = %W[
      --disable-dependency-tracking
      --prefix=#{prefix}
      --enable-jpg-shared=no
      --enable-png-shared=no
      --enable-tif-shared=no
      --enable-webp-shared=no
    ]
    args << "--enable-imageio=no" if build.without?("imageio")

    system "./configure", *args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <SDL2/SDL_image.h>

      int main()
      {
          int INIT_FLAGS = IMG_INIT_JPG | IMG_INIT_PNG | IMG_INIT_TIF | IMG_INIT_WEBP;
          int result = IMG_Init(INIT_FLAGS);
          IMG_Quit();
          return result == INIT_FLAGS ? EXIT_SUCCESS : EXIT_FAILURE;
      }
    C
    system ENV.cc, "test.c", "-I#{HOMEBREW_PREFIX}/include", "-L#{lib}", "-lSDL2_image", "-o", "test"
    system "./test"
  end
end
__END__
--- IMG_ImageIO.m.orig	2016-01-03 05:52:28.000000000 +0000
+++ IMG_ImageIO.m	2026-12-19 22:40:41.000000000 +0000
@@ -333,12 +333,16 @@
 }
 static SDL_Surface* Create_SDL_Surface_From_CGImage(CGImageRef image_ref)
 {
+#if MAC_OS_X_VERSION_MIN_REQUIRED >= 1050
     CGColorSpaceRef color_space = CGImageGetColorSpace(image_ref);
     if (CGColorSpaceGetModel(color_space) == kCGColorSpaceModelIndexed) {
         return Create_SDL_Surface_From_CGImage_Index(image_ref);
     } else {
+#endif
         return Create_SDL_Surface_From_CGImage_RGB(image_ref);
+#if MAC_OS_X_VERSION_MIN_REQUIRED >= 1050
     }
+#endif
 }
 
 
