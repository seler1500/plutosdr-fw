#!/bin/sh
# GCC >= 15 rejects m4 1.4.19's [[__nodiscard__]] placement in buildroot's generated
# host-m4 lib/config.h ("_GL_ATTRIBUTE_NODISCARD"). The file only exists after the
# first buildroot configure of host-m4 has run (the build fails there), so:
#   1) bash build_nano.sh            -> fails configuring/compiling host-m4
#   2) scripts/nano_fix_host_m4.sh   -> patch generated config.h
#   3) bash build_nano.sh            -> continues
set -e
cd "$(dirname "$0")/.."
f=$(ls buildroot/output/build/host-m4-*/lib/config.h 2>/dev/null | head -1)
if [ -z "$f" ]; then
    echo "host-m4 config.h not generated yet; run build_nano.sh once first" >&2
    exit 1
fi
cp -n "$f" "$f.bak" 2>/dev/null || true
sed -i 's/# define _GL_ATTRIBUTE_NODISCARD \[\[__nodiscard__\]\]/# define _GL_ATTRIBUTE_NODISCARD __attribute__ ((__warn_unused_result__))/' "$f"
# also catch the plain spelling used by some m4 generator versions
sed -i 's/# define _GL_ATTRIBUTE_NODISCARD \[\[nodiscard\]\]/# define _GL_ATTRIBUTE_NODISCARD __attribute__ ((__warn_unused_result__))/' "$f"
grep -n "_GL_ATTRIBUTE_NODISCARD" "$f" | head -4
echo "patched $f"
