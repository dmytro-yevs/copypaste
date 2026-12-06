#include "linux_release_page.h"

namespace {

constexpr gchar kRepositoryPath[] = "/dmytro-yevs/copypaste";

// The path of an https://github.com URL without credentials, a port or
// dot segments; null for any other URL.
gchar* trusted_github_path(const gchar* url) {
  if (url == nullptr) return nullptr;
  g_autoptr(GError) error = nullptr;
  g_autoptr(GUri) uri = g_uri_parse(url, G_URI_FLAGS_NONE, &error);
  if (uri == nullptr || g_strcmp0(g_uri_get_scheme(uri), "https") != 0 ||
      g_strcmp0(g_uri_get_host(uri), "github.com") != 0 ||
      g_uri_get_userinfo(uri) != nullptr ||
      (g_uri_get_port(uri) != -1 && g_uri_get_port(uri) != 443)) return nullptr;
  const gchar* path = g_uri_get_path(uri);
  if (path == nullptr) return nullptr;
  g_auto(GStrv) parts = g_strsplit(path, "/", -1);
  for (gchar** part = parts; *part != nullptr; ++part) {
    if (g_strcmp0(*part, ".") == 0 || g_strcmp0(*part, "..") == 0)
      return nullptr;
  }
  return g_strdup(path);
}

bool is_release_path(const gchar* path) {
  g_autofree gchar* prefix = g_strconcat(kRepositoryPath, "/releases/", nullptr);
  return g_str_has_prefix(path, prefix);
}

}  // namespace

bool is_linux_release_page_url(const gchar* url) {
  g_autofree gchar* path = trusted_github_path(url);
  return path != nullptr && is_release_path(path);
}

bool is_linux_project_page_url(const gchar* url) {
  g_autofree gchar* path = trusted_github_path(url);
  if (path == nullptr) return false;
  g_autofree gchar* issue = g_strconcat(kRepositoryPath, "/issues/new", nullptr);
  return is_release_path(path) || g_strcmp0(path, kRepositoryPath) == 0 ||
         g_strcmp0(path, issue) == 0;
}
