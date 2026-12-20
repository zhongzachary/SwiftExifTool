// SPDX-License-Identifier: MIT
#include "CExifPerl.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static const char *root, *exif;
static int call(const char *op, const char *src, const char *dst, const char *changes, int allow_overwrite, const char *expected) {
    char *out = NULL;
    if (!set_execute(root, exif, "", op, src, dst, changes, allow_overwrite, &out)) {
        fprintf(stderr, "%s failed: %s\n", op, out ? out : "no result"); set_free(out); return 0;
    }
    int ok = out && strstr(out, expected);
    if (!ok) fprintf(stderr, "%s returned unexpected result: %.250s\n", op, out ? out : "(null)");
    set_free(out); return ok;
}
int main(int argc, char **argv) {
    if (argc != 10) return 2;
    root = argv[1]; exif = argv[2];
    const char *edit = "494644303a417274697374\t5a686f6e6720e4b8ad"; /* IFD0:Artist = Zhong 中 */
    const char *overwriteEdit = "494644303a417274697374\t4f76657277726974652054657374"; /* IFD0:Artist = Overwrite Test */
    if (!call("read", argv[3], "", "", 0, "OK\t4a504547\t1\t")) return 1;
    if (!call("write", argv[3], argv[5], edit, 0, "OK")) return 1;
    if (!call("read", argv[5], "", "", 0, "5a686f6e6720e4b8ad")) return 1;
    if (!call("write", argv[3], argv[5], edit, 0, "ERR\t")) return 1;
    if (!call("write", argv[3], argv[5], overwriteEdit, 1, "OK")) return 1;
    if (!call("read", argv[5], "", "", 0, "4f76657277726974652054657374")) return 1;
    if (!call("read", argv[4], "", "", 0, "OK\t524146\t1\t")) return 1;
    if (!call("write", argv[4], argv[6], edit, 0, "OK")) return 1;
    if (!call("read", argv[6], "", "", 0, "5a686f6e6720e4b8ad")) return 1;
    if (!call("read", argv[7], "", "", 0, "OK\t4d5033\t0\t")) return 1;
    if (!call("read", argv[8], "", "", 0, "OK\t504e47\t1\t")) return 1;
    if (!call("read", argv[9], "", "", 0, "OK\t504446\t1\t")) return 1;
    puts("PASS: embedded Perl reads JPEG, RAF, MP3, PNG and PDF; writes copies, preserves Unicode, refuses existing output by default and overwrites when allowed");
    return 0;
}
