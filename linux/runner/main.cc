#include "my_application.h"

#include <stdio.h>
#include <unistd.h>

int main(int argc, char** argv) {
  g_autoptr(MyApplication) app = my_application_new();
  int status = g_application_run(G_APPLICATION(app), argc, argv);

  // End the process here instead of returning. Returning runs the exit
  // handlers and destructors of every loaded library while preview workers may
  // still be inside a libvips/LibRaw/libheif decode, which can't be
  // interrupted: they crashed on state that was just destroyed (GitHub #41).
  // Everything that has to be saved already is: CullimingoApp finishes sidecar,
  // settings and log writes and closes the database before it allows the exit.
  fflush(nullptr);
  _exit(status);
}
