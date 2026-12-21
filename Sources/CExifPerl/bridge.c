// SPDX-License-Identifier: MIT
#include "CExifPerl.h"
#include <TargetConditionals.h>
#include <stdlib.h>
#include <string.h>
#if TARGET_OS_IOS || TARGET_OS_OSX || defined(SWIFTEXIFTOOL_HOST_TEST)
#include <EXTERN.h>
#include <perl.h>
#include <crt_externs.h>
#include <pthread.h>

static PerlInterpreter *interpreter;
static pthread_mutex_t perl_lock = PTHREAD_MUTEX_INITIALIZER;
static int init_attempted;
static char init_error[2048];
#ifdef SWIFTEXIFTOOL_HOST_TEST
EXTERN_C void boot_DynaLoader(pTHX_ CV *cv);
static void xs_init(pTHX) { newXS("DynaLoader::boot_DynaLoader", boot_DynaLoader, __FILE__); }
#else
EXTERN_C void boot_Fcntl(pTHX_ CV *cv);
EXTERN_C void boot_Encode(pTHX_ CV *cv);
EXTERN_C void boot_Storable(pTHX_ CV *cv);
EXTERN_C void boot_Digest__MD5(pTHX_ CV *cv);
static void xs_init(pTHX) {
    newXS("Fcntl::bootstrap", boot_Fcntl, __FILE__);
    newXS("Encode::bootstrap", boot_Encode, __FILE__);
    newXS("Storable::bootstrap", boot_Storable, __FILE__);
    newXS("Digest::MD5::bootstrap", boot_Digest__MD5, __FILE__);
}
#endif
static void initialize(const char *app_dir, const char *exif_dir, const char *stdlib_dir) {
    int *argc = _NSGetArgc(); char ***argv = _NSGetArgv(); char ***env = _NSGetEnviron();
    PERL_SYS_INIT3(argc, argv, env);
    interpreter = perl_alloc();
    if (!interpreter) { strcpy(init_error, "perl_alloc failed"); return; }
    perl_construct(interpreter);
    PERL_SET_CONTEXT(interpreter);
    static char zero[] = "embedded-perl", include[] = "-I", execute[] = "-e", script[] = "use App::Writer; 1;";
    static char *args[10];
    args[0] = zero; args[1] = include; args[2] = strdup(app_dir);
    args[3] = include; args[4] = strdup(exif_dir);
#ifdef SWIFTEXIFTOOL_HOST_TEST
    (void)stdlib_dir; args[5] = execute; args[6] = script;
    int perl_argc = 7;
#else
    args[5] = include; args[6] = strdup(stdlib_dir); args[7] = execute; args[8] = script;
    int perl_argc = 9;
    if (!args[6]) { strcpy(init_error, "Out of memory"); return; }
#endif
    if (!args[2] || !args[4]) { strcpy(init_error, "Out of memory"); return; }
    if (perl_parse(interpreter, xs_init, perl_argc, args, NULL) != 0) {
        strcpy(init_error, "Failed to initialize the embedded Perl modules"); return;
    }
    PERL_SET_CONTEXT(interpreter);
}
int set_execute(const char *app_dir, const char *exif_dir, const char *stdlib_dir,
                const char *operation, const char *source, const char *destination,
                const char *edits, int allow_overwrite, char **output) {
    if (!output) return 0;
    *output = NULL;
    pthread_mutex_lock(&perl_lock);
    if (!init_attempted) { init_attempted = 1; initialize(app_dir, exif_dir, stdlib_dir); }
    if (!interpreter || init_error[0]) {
        *output = strdup(init_error[0] ? init_error : "Perl initialization failed");
        pthread_mutex_unlock(&perl_lock); return 0;
    }
    PERL_SET_CONTEXT(interpreter);
    dTHXa(interpreter);
    dSP; ENTER; SAVETMPS; PUSHMARK(SP);
    XPUSHs(sv_2mortal(newSVpv(source, 0)));
    XPUSHs(sv_2mortal(newSVpv(destination ? destination : "", 0)));
    XPUSHs(sv_2mortal(newSVpv(edits ? edits : "", 0)));
    XPUSHs(sv_2mortal(newSViv(allow_overwrite ? 1 : 0)));
    PUTBACK;
    const char *function = !strcmp(operation, "read") ? "App::Writer::read_metadata" :
                           !strcmp(operation, "write") ? "App::Writer::write_metadata" : NULL;
    int ok = 0;
    if (!function) { *output = strdup("Unknown operation"); }
    else {
        SSize_t count = call_pv(function, G_SCALAR | G_EVAL);
        SPAGAIN;
        if (SvTRUE(ERRSV)) *output = strdup(SvPV_nolen(ERRSV));
        else if (count != 1) *output = strdup("Unexpected Perl return value");
        else { SV *value = POPs; STRLEN len; const char *s = SvPV(value, len); *output = malloc(len + 1); if (*output) { memcpy(*output, s, len); (*output)[len] = 0; ok = 1; } }
    }
    PUTBACK; FREETMPS; LEAVE;
    pthread_mutex_unlock(&perl_lock);
    return ok;
}
#else
int set_execute(const char *a,const char *b,const char *c,const char *d,const char *e,const char *f,const char *g,int h,char **output) {
    (void)a;(void)b;(void)c;(void)d;(void)e;(void)f;(void)g;(void)h;
    if (output) *output = strdup("SwiftExifTool supports iOS, iPadOS, and macOS only."); return 0;
}
#endif
void set_free(char *output) { free(output); }
