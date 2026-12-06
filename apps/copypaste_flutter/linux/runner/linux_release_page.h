#ifndef COPYPASTE_LINUX_RELEASE_PAGE_H_
#define COPYPASTE_LINUX_RELEASE_PAGE_H_

#include <glib.h>

bool is_linux_release_page_url(const gchar* url);

// Release notes, the README and the new-issue form of this repository.
bool is_linux_project_page_url(const gchar* url);

#endif  // COPYPASTE_LINUX_RELEASE_PAGE_H_
