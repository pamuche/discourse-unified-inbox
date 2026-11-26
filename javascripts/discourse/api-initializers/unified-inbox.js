import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";

export default apiInitializer("1.8.0", (api) => {
  const user = api.getCurrentUser();
  if (!user) {
    return;
  }
  const name =
    settings.unified_inbox_name || i18n(themePrefix("unified_inbox.title"));

  // Sidebar link (the core messages dropdown can't take custom rows safely).
  api.addCommunitySectionLink({
    name: "unified-inbox",
    href: `/u/${encodeURIComponent(user.username)}/messages/unified`,
    title: name,
    text: name,
    icon: "inbox",
  });
});
