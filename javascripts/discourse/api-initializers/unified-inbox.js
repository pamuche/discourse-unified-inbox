import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";

export default apiInitializer("1.8.0", (api) => {
  if (!api.getCurrentUser()) {
    return;
  }
  try {
    api.addUserMessagesNavigationDropdownRow(
      "userPrivateMessages.unified",
      settings.unified_inbox_name || i18n(themePrefix("unified_inbox.title")),
      "inbox"
    );
  } catch (e) {
    // eslint-disable-next-line no-console
    console.warn("[unified-inbox] could not add nav row", e);
  }
});
