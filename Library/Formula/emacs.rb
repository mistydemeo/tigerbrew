class Emacs < Formula
  desc "GNU Emacs text editor"
  homepage "https://www.gnu.org/software/emacs/"
  url "http://ftpmirror.gnu.org/emacs/emacs-31.1.tar.xz"
  mirror "https://ftp.gnu.org/gnu/emacs/emacs-31.1.tar.xz"
  sha256 "1da5790d9580c81932b5bf700633114468da7b3412d69faa767daebf974f4586"

  bottle do
    revision 1
    sha256 "a799ddefe9768259397652a2b9d40e0b0a8907f658e288dc2096a3f4777a421b" => :el_capitan
    sha256 "ff8230366edd23657a2b2ddcd7fcfc49b3f8ff78a5b2be620908651dd7d2ea94" => :yosemite
    sha256 "3af5f90d7177e8185db5e288f7ead4210156c896b652450117fa8fc3e232bc39" => :mavericks
    sha256 "79b8a1ad560779dc60b8abf4f178684a240c47905324181642d56a6e5cabe7a8" => :mountain_lion
  end

  # Emacs 31's configure refuses Darwin 8/9/10 and every architecture except
  # i[3456]86, x86_64, arm and aarch64:
  #
  #   configure: error: Emacs does not support 'powerpc-apple-darwin9.8.0' systems.
  #
  # The C sources build on Leopard with gcc-14, so this is a policy check,
  # not a technical limit. The generated configure is patched rather than
  # configure.ac, so that building a release tarball does not need autoconf.
  # This is the same change MacPorts makes in
  # editors/emacs/files/patch-allow-powerpc.diff.
  patch :DATA

  head do
    url "http://git.sv.gnu.org/r/emacs.git"
    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "texinfo" => :build
  end

  option "with-cocoa", "Build a Cocoa version of emacs"
  option "without-libxml2", "Don't build with libxml2 support"

  deprecated_option "cocoa" => "with-cocoa"
  deprecated_option "with-x" => "with-x11"

  depends_on "pkg-config" => :build

  # Emacs 31 uses static_assert and the C23 headers <stdbit.h> and
  # <stdckdint.h>; gnulib supplies the latter when the system has neither.
  # Apple's gcc-4.2 cannot compile it, so on Leopard and older the
  # CompilerSelector falls back to Tigerbrew's gcc-14 and the dependency
  # has to be declared. This leaves Lion and newer on Apple clang; that
  # path is untested, in particular on Intel.
  depends_on "gcc" => :build if MacOS.version < :lion

  # configure links against libgmp when it finds it and silently falls back
  # to the bundled mini-gmp otherwise. Make it a hard dependency so the
  # installed binary always uses the external library.
  depends_on "gmp"

  depends_on :x11 => :optional
  depends_on "d-bus" => :optional
  depends_on "gnutls" => :optional
  depends_on "librsvg" => :optional
  depends_on "imagemagick" => :optional
  depends_on "mailutils" => :optional
  depends_on "glib" => :optional
  depends_on :macos => :snow_leopard if build.with? "cocoa"

  if build.with? "x11"
    depends_on "freetype" => :recommended
    depends_on "fontconfig" => :recommended
  end

  fails_with :gcc_4_0 do
    cause "Emacs 31 requires C11 and C23 headers (static_assert, stdbit.h)."
  end

  fails_with :gcc do
    cause "Emacs 31 requires C11 and C23 headers (static_assert, stdbit.h)."
  end

  fails_with :llvm do
    cause "Emacs 31 requires C11 and C23 headers (static_assert, stdbit.h)."
  end

  def install
    args = ["--prefix=#{prefix}",
            "--enable-locallisppath=#{HOMEBREW_PREFIX}/share/emacs/site-lisp",
            "--infodir=#{info}/emacs",
            "--disable-silent-rules"]

    args << "--with-file-notification=gfile" if build.with? "glib"

    if build.with? "libxml2"
      args << "--with-xml2"
    else
      args << "--without-xml2"
    end

    if build.with? "d-bus"
      args << "--with-dbus"
    else
      args << "--without-dbus"
    end

    if build.with? "gnutls"
      args << "--with-gnutls"
    else
      args << "--without-gnutls"
    end

    args << "--with-rsvg" if build.with? "librsvg"
    args << "--with-imagemagick" if build.with? "imagemagick"

    # Emacs 24's configure had --without-popmail; Emacs 31 replaced it with
    # --with-mailutils (configure --help: "rely on GNU Mailutils").
    args << "--with-mailutils" if build.with? "mailutils"

    # configure treats GMP as optional and falls back to the bundled
    # mini-gmp when libgmp is missing ("this is the default on systems
    # lacking libgmp"). gmp is a dependency, so ask for it explicitly and
    # let configure fail rather than silently switch to the fallback.
    args << "--with-libgmp"

    # Keep the build to the feature set tested on PowerPC. The matching
    # libraries are not dependencies, so configure would leave these off
    # anyway; passing them keeps the result independent of what happens to
    # be installed in the prefix.
    args << "--without-modules"
    args << "--with-native-compilation=no"
    args << "--without-sqlite3"
    args << "--without-tree-sitter"
    args << "--without-cairo"
    args << "--without-harfbuzz"
    args << "--without-lcms2"

    system "./autogen.sh" if build.head?

    if build.with? "cocoa"
      args << "--with-ns" << "--disable-ns-self-contained"
      system "./configure", *args
      system "make"
      system "make", "install"
      prefix.install "nextstep/Emacs.app"

      # Replace the symlink with one that avoids starting Cocoa.
      (bin/"emacs").unlink # Kill the existing symlink
      (bin/"emacs").write <<-EOS.undent
        #!/bin/bash
        exec #{prefix}/Emacs.app/Contents/MacOS/Emacs -nw  "$@"
      EOS
    else
      if build.with? "x11"
        # These libs are not specified in xft's .pc. See:
        # https://trac.macports.org/browser/trunk/dports/editors/emacs/Portfile#L74
        # https://github.com/Homebrew/homebrew/issues/8156
        ENV.append "LDFLAGS", "-lfreetype -lfontconfig"
        args << "--with-x"
        args << "--with-gif=no" << "--with-tiff=no" << "--with-jpeg=no"
      else
        args << "--without-x"
      end
      args << "--without-ns"

      system "./configure", *args
      system "make"
      system "make", "install"
    end
  end

  def caveats
    s = ""
    if build.with? "cocoa"
      s += <<-EOS.undent
        A command line wrapper for the cocoa app was installed to:
          #{bin}/emacs
      EOS
    end
    if MacOS.version <= :leopard
      s += <<-EOS.undent
        On Leopard and older, TMPDIR is not set in login shells. `emacs
        --daemon` puts its socket in /tmp/emacs<uid>, but `emacsclient`
        looks in $DARWIN_USER_TEMP_DIR. Run `TMPDIR=/tmp emacsclient`, or
        pass `-s /tmp/emacs<uid>/server`.
      EOS
    end
    s.empty? ? nil : s
  end

  def plist; <<-EOS.undent
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
      <key>Label</key>
      <string>#{plist_name}</string>
      <key>ProgramArguments</key>
      <array>
        <string>#{opt_bin}/emacs</string>
        <string>--daemon</string>
      </array>
      <key>RunAtLoad</key>
      <true/>
    </dict>
    </plist>
    EOS
  end

  test do
    assert_match "GNU Emacs #{version}", shell_output("#{bin}/emacs --version")
    assert_equal "4", shell_output("#{bin}/emacs --batch --eval='(print (+ 2 2))'").strip

    # Exercise file and directory I/O. O_CLOEXEC is missing from the Leopard
    # SDK, and gnulib replaces open() to emulate it: a broken replacement
    # fails this read with EINVAL.
    (testpath/"hello.txt").write "hello\n"
    assert_equal "hello", shell_output(
      "#{bin}/emacs --batch --eval='(with-temp-buffer (insert-file-contents \"#{testpath}/hello.txt\") (princ (buffer-string)))'"
    ).strip
    assert_match "hello.txt", shell_output(
      "#{bin}/emacs --batch --eval='(princ (directory-files \"#{testpath}\"))'"
    )
  end
end

__END__
--- a/configure
+++ b/configure
@@ -9137,11 +9137,6 @@
 
   ## Apple Darwin / macOS
   *-apple-darwin* )
-    case "${canonical}" in
-      *-apple-darwin[0-9].*) unported=yes ;;
-      i[3456]86-* | x86_64-* | arm-* | aarch64-* )  ;;
-      * )            unported=yes ;;
-    esac
     opsys=darwin
     ## FIXME: Find a way to use Fink if available (Bug#11507).
   ;;
