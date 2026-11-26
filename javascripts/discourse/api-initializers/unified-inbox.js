import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";
import { injectIntoInboxSection } from "../lib/inbox-section-link";

export default apiInitializer("1.8.0", (api) => {
  const user = api.getCurrentUser();
  if (!user) {
    return;
  }
  const name =
    settings.unified_inbox_name || i18n(themePrefix("unified_inbox.title"));

  // Messages dropdown ("Posteingang" menu on /u/<user>/messages).
  // Same API discourse-assign uses; requires the route to be registered.
  if (settings.show_in_messages_dropdown) {
    try {
      api.addUserMessagesNavigationDropdownRow(
        "userPrivateMessages.unified",
        name,
        "inbox"
      );
    } catch (e) {
      // eslint-disable-next-line no-console
      console.warn("[unified-inbox] dropdown row failed", e);
    }
  }

  if (!settings.show_in_sidebar) {
    return;
  }
  const href = `/u/${encodeURIComponent(user.username)}/messages/unified`;

  if (settings.sidebar_placement !== "community") {
    injectIntoInboxSection(api, {
      href,
      name,
      sectionName: settings.inbox_section_name,
      position: settings.sidebar_placement === "inbox_section_top" ? "top" : "bottom",
    });
    return;
  }

  // Sidebar link in the community section.
  api.addCommunitySectionLink({
    name: "unified-inbox",
    href,
    title: name,
    text: name,
    icon: "inbox",
  });
});
