/* pty-size-harness.c - a VTE terminal must not be left with 0 columns on
 * OpenBSD when the shell opens the pty slave after VTE set the size.
 *
 * OpenBSD's ttyopen() (sys/kern/tty.c) clears the window size when the
 * slave of a pty is opened for the first time.  VTE sets the size when it
 * is given the pty; the shell opens the slave afterwards, so the size is
 * 0x0 again.  VTE reads the size back when it is measured, so a measure
 * then leaves it with 0 columns, which VTE does not expect when output
 * such as "\nThe default ..." arrives.
 *
 * Steps, as Ptyxis does them: the window is shown (the font is loaded),
 * the terminal is given a pty from vte_pty_new_sync(), the slave is
 * opened at once (the shell starting; before that the master reports
 * end of file and VTE would drop the pty), and the terminal is measured.
 *
 * The terminal is a subclass whose measure and size_allocate chain up and
 * then, when built with -DWITH_PTYXIS_PTY_SIZE and src/ptyxis-pty-size.c
 * from the patched Ptyxis tree, call ptyxis_pty_size_repair(), as
 * PtyxisTerminal does.
 *
 * Checks: after the measure the terminal has at least 1 column and row;
 * after the output it is still running and shows the text.  Without the
 * repair the program stops after the first check, without feeding the
 * text.
 *
 * Usage: pty-size-harness
 * Exit:  0 = all checks pass, 1 = a check failed, 3 = could not run
 */
#include <fcntl.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <gtk/gtk.h>
#include <vte/vte.h>

#ifdef WITH_PTYXIS_PTY_SIZE
#include "ptyxis-pty-size.h"
#endif

#define TEST_TYPE_TERMINAL (test_terminal_get_type ())
G_DECLARE_FINAL_TYPE (TestTerminal, test_terminal, TEST, TERMINAL, VteTerminal)

struct _TestTerminal { VteTerminal parent_instance; };
G_DEFINE_FINAL_TYPE (TestTerminal, test_terminal, VTE_TYPE_TERMINAL)

static void
test_terminal_measure (GtkWidget      *widget,
                       GtkOrientation  orientation,
                       int             for_size,
                       int            *minimum,
                       int            *natural,
                       int            *minimum_baseline,
                       int            *natural_baseline)
{
  GTK_WIDGET_CLASS (test_terminal_parent_class)->measure (widget, orientation, for_size,
                                                          minimum, natural,
                                                          minimum_baseline, natural_baseline);
#ifdef WITH_PTYXIS_PTY_SIZE
  ptyxis_pty_size_repair (VTE_TERMINAL (widget));
#endif
}

static void
test_terminal_size_allocate (GtkWidget *widget,
                             int        width,
                             int        height,
                             int        baseline)
{
  GTK_WIDGET_CLASS (test_terminal_parent_class)->size_allocate (widget, width, height, baseline);
#ifdef WITH_PTYXIS_PTY_SIZE
  ptyxis_pty_size_repair (VTE_TERMINAL (widget));
#endif
}

static void
test_terminal_class_init (TestTerminalClass *klass)
{
  GTK_WIDGET_CLASS (klass)->measure = test_terminal_measure;
  GTK_WIDGET_CLASS (klass)->size_allocate = test_terminal_size_allocate;
}

static void
test_terminal_init (TestTerminal *self)
{
}

static GtkWidget *term;
static VtePty *pty;
static int failures;

static void
show (const char *when)
{
  int rows = -1, cols = -1;

  vte_pty_get_size (pty, &rows, &cols, NULL);
  g_print ("  %-28s terminal=%ldx%ld pty=%dx%d\n", when,
           vte_terminal_get_column_count (VTE_TERMINAL (term)),
           vte_terminal_get_row_count (VTE_TERMINAL (term)),
           cols, rows);
}

static void
check (gboolean ok, const char *what)
{
  g_print ("%s %s\n", ok ? "PASS" : "FAIL", what);
  if (!ok)
    failures++;
}

static gboolean
finish (gpointer data)
{
  char *text = vte_terminal_get_text_format (VTE_TERMINAL (term), VTE_FORMAT_TEXT);

  show ("after the output");
  check (text != NULL && strstr (text, "The default") != NULL,
         "the terminal is running and shows the text");
  check (vte_terminal_get_column_count (VTE_TERMINAL (term)) >= 2,
         "the terminal has at least 2 columns after the next allocation");
  g_free (text);
  g_print ("%s: %d check(s) failed\n", failures ? "FAIL" : "PASS", failures);
  exit (failures ? 1 : 0);
}

int
main (int argc, char **argv)
{
  GError *error = NULL;
  GtkWidget *window;
  int min, nat, slave, i;

  gtk_init ();

#ifdef WITH_PTYXIS_PTY_SIZE
  g_print ("INFO:  with src/ptyxis-pty-size.c from Ptyxis\n");
#else
  g_print ("INFO:  without the Ptyxis change (GTK and VTE only)\n");
#endif

  window = gtk_window_new ();
  term = g_object_new (TEST_TYPE_TERMINAL, NULL);
  gtk_window_set_child (GTK_WINDOW (window), term);
  gtk_window_present (GTK_WINDOW (window));
  while (!gtk_widget_get_mapped (term))
    g_main_context_iteration (NULL, TRUE);
  for (i = 0; i < 50; i++)
    g_main_context_iteration (NULL, FALSE);

  pty = vte_pty_new_sync (VTE_PTY_DEFAULT, NULL, &error);
  if (pty == NULL)
    {
      g_printerr ("ERROR: %s\n", error->message);
      return 3;
    }
  vte_terminal_set_pty (VTE_TERMINAL (term), pty);
  show ("shown, pty set");

  slave = open (ptsname (vte_pty_get_fd (pty)), O_RDWR | O_NOCTTY);
  if (slave < 0)
    {
      g_printerr ("ERROR: cannot open the pty slave\n");
      return 3;
    }
  show ("slave opened");

  /* Drop GTK's cached size so that the terminal is measured again. */
  gtk_widget_queue_resize (term);
  gtk_widget_measure (term, GTK_ORIENTATION_HORIZONTAL, -1, &min, &nat, NULL, NULL);
  show ("measured");
  check (vte_terminal_get_column_count (VTE_TERMINAL (term)) > 0 &&
         vte_terminal_get_row_count (VTE_TERMINAL (term)) > 0,
         "the terminal has columns and rows after the measure");
  if (failures)
    {
      g_print ("  (not feeding the text)\n");
      return 1;
    }

  g_print ("  feeding \"\\nThe default\"\n");
  vte_terminal_feed (VTE_TERMINAL (term), "\nThe default", -1);
  g_timeout_add (1000, finish, NULL);
  for (;;)
    g_main_context_iteration (NULL, TRUE);
}
