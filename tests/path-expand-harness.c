/*
 * path-expand-harness.c - check ptyxis_path_expand() from the patched source
 *
 * check-path-expand.sh extracts ptyxis_path_expand() from the patched
 * src/ptyxis-util.c into path-expand-func.c and builds it together with this
 * file.  wordexp(3) is replaced with a stub (-Wl,--wrap=wordexp) that fails
 * when FAIL_WORDEXP is set, so the fallback path can be tested on any host.
 */

#include <glib.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wordexp.h>

char *ptyxis_path_expand (const char *path);

int __real_wordexp (const char *words, wordexp_t *pwordexp, int flags);
int __wrap_wordexp (const char *words, wordexp_t *pwordexp, int flags);

int
__wrap_wordexp (const char *words, wordexp_t *pwordexp, int flags)
{
  if (g_getenv ("FAIL_WORDEXP") != NULL)
    return WRDE_NOSPACE;
  return __real_wordexp (words, pwordexp, flags);
}

static int failures;

static void
expect (const char *input, const char *expected)
{
  char *got = ptyxis_path_expand (input);

  if (g_strcmp0 (got, expected) != 0)
    {
      printf ("FAIL: %s -> %s (expected %s)\n", input, got ? got : "(null)", expected);
      failures++;
    }
  else
    printf ("PASS: %s -> %s\n", input, got);

  g_free (got);
}

int
main (void)
{
  const char *home = g_get_home_dir ();
  char *home_abc = g_build_filename (home, "abc", NULL);
  char *home_rel = g_build_filename (home, "rel/dir", NULL);

  printf ("wordexp: %s\n", g_getenv ("FAIL_WORDEXP") ? "fails" : "normal");

  expect ("~/abc", home_abc);
  expect ("$HOME/abc", home_abc);
  expect ("~", home);
  expect ("/tmp/x", "/tmp/x");
  expect ("rel/dir", home_rel);

  g_free (home_abc);
  g_free (home_rel);

  return failures == 0 ? 0 : 1;
}
