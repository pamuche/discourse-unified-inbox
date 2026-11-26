import DiscourseRoute from "discourse/routes/discourse";
import { i18n } from "discourse-i18n";
import { ajax } from "discourse/lib/ajax";

export default class UserPrivateMessagesUnified extends DiscourseRoute {
  async model() {
    const user = this.modelFor("user");
    const username = user.username_lower || user.username.toLowerCase();
    const data = await ajax(`/u/${encodeURIComponent(username)}.json`);
    const groups = (data.user?.groups || []).filter((g) => g.has_messages);
    return { username, groups };
  }

  titleToken() {
    return settings.unified_inbox_name || i18n(themePrefix("unified_inbox.title"));
  }
}
