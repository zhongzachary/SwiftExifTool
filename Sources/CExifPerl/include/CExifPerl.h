/* SPDX-License-Identifier: MIT */
#ifndef CEXIFPERL_H
#define CEXIFPERL_H
#include <stddef.h>
/* Output is allocated by the bridge and must be released with set_free. */
int set_execute(const char *app_dir, const char *exif_dir, const char *stdlib_dir,
                const char *operation, const char *source, const char *destination,
                const char *edits, int allow_overwrite, char **output);
void set_free(char *output);
#endif
