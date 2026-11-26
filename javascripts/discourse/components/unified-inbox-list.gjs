import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import avatar from "discourse/helpers/avatar";
import formatDate from "discourse/helpers/format-date";
import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

const PERSONAL = "__personal__";

export default class UnifiedInboxList extends Component {
  @tracked rows = [];
  @tracked loading = false;
  sources = [];
  byId = new Map();
  users = new Map();

  constructor() {
    super(...arguments);
    const u = encodeURIComponent(this.args.username);
    if (settings.include_personal_inbox) {
      this.sources.push({
        key: PERSONAL,
        label:
          settings.personal_inbox_name ||
          i18n(themePrefix("unified_inbox.personal")),
        href: `/u/${u}/messages`,
        next: `/topics/private-messages/${u}.json`,
      });
    }
    for (const g of this.args.groups || []) {
      const name = encodeURIComponent(g.name);
      this.sources.push({
        key: g.name,
        label: g.full_name || g.name,
        href: `/u/${u}/messages/group/${name}`,
        next: `/topics/private-messages-group/${u}/${name}.json`,
      });
    }
    this.loadMore();
  }

  get canLoadMore() {
    return this.sources.some((s) => s.next);
  }

  @action
  async loadMore() {
    if (this.loading) {
      return;
    }
    this.loading = true;
    try {
      const pending = this.sources.filter((s) => s.next);
      const results = await Promise.all(
        pending.map((s) =>
          ajax(s.next.replace(/^\/topics\/([^?]*?)(\.json)?(\?|$)/, "/topics/$1.json$3"))
            .then((r) => [s, r])
            .catch(() => [s, null])
        )
      );
      for (const [source, res] of results) {
        source.next = null;
        if (!res) {
          continue;
        }
        (res.users || []).forEach((u) => this.users.set(u.id, u));
        const list = res.topic_list || {};
        for (const t of list.topics || []) {
          let row = this.byId.get(t.id);
          if (!row) {
            row = { topic: t, inboxes: [] };
            this.byId.set(t.id, row);
          }
          if (!row.inboxes.includes(source)) {
            row.inboxes.push(source);
          }
        }
        if (list.more_topics_url && (list.topics || []).length) {
          source.next = list.more_topics_url;
        }
      }
      this.rows = [...this.byId.values()]
        .map((r) => ({
          ...r,
          // group inboxes first, personal tag only if it's not also a group message
          tags: r.inboxes.some((s) => s.key !== PERSONAL)
            ? r.inboxes.filter((s) => s.key !== PERSONAL)
            : r.inboxes,
          posters: (r.topic.posters || [])
            .map((p) => this.users.get(p.user_id))
            .filter(Boolean)
            .slice(0, 5),
        }))
        .sort(
          (a, b) =>
            new Date(b.topic.bumped_at || b.topic.last_posted_at) -
            new Date(a.topic.bumped_at || a.topic.last_posted_at)
        );
    } catch (e) {
      popupAjaxError(e);
    } finally {
      this.loading = false;
    }
  }

  topicUrl(t) {
    const n = t.last_read_post_number
      ? `/${Math.min(t.last_read_post_number + 1, t.highest_post_number)}`
      : "";
    return `/t/${t.slug}/${t.id}${n}`;
  }

  isUnread(t) {
    return (
      t.unseen ||
      (t.last_read_post_number &&
        t.last_read_post_number < t.highest_post_number)
    );
  }

  <template>
    <div class="unified-inbox">
      <table class="topic-list unified-inbox__list">
        <thead class="topic-list-header">
          <tr>
            <th class="default">{{i18n (themePrefix "unified_inbox.topic")}}</th>
            <th class="posters"></th>
            <th class="posts num">{{i18n (themePrefix "unified_inbox.replies")}}</th>
            <th class="activity num">{{i18n (themePrefix "unified_inbox.activity")}}</th>
          </tr>
        </thead>
        <tbody class="topic-list-body">
          {{#each this.rows as |row|}}
            <tr class="topic-list-item {{if (this.isUnread row.topic) 'unread'}}">
              <td class="main-link topic-list-data">
                <span class="link-top-line">
                  <a href={{this.topicUrl row.topic}} class="title raw-link raw-topic-link">{{row.topic.fancy_title}}</a>
                  {{#if row.topic.unseen}}
                    <span class="badge badge-notification new-topic"></span>
                  {{/if}}
                </span>
                <div class="link-bottom-line unified-inbox__tags">
                  {{#each row.tags as |src|}}
                    <a href={{src.href}} class="unified-inbox__tag {{if (eq src.key '__personal__') '--personal'}}">
                      {{icon (if (eq src.key "__personal__") "user" "users")}}
                      {{src.label}}
                    </a>
                  {{/each}}
                </div>
              </td>
              <td class="posters topic-list-data">
                {{#each row.posters as |u|}}
                  {{avatar u imageSize="small"}}
                {{/each}}
              </td>
              <td class="num posts topic-list-data">{{row.topic.reply_count}}</td>
              <td class="num activity topic-list-data">
                {{formatDate row.topic.bumped_at format="tiny" noTitle="true"}}
              </td>
            </tr>
          {{/each}}
        </tbody>
      </table>

      {{#if this.loading}}
        <div class="spinner"></div>
      {{else if (eq this.rows.length 0)}}
        <p class="unified-inbox__empty">{{i18n (themePrefix "unified_inbox.empty")}}</p>
      {{else if this.canLoadMore}}
        <button type="button" class="btn btn-default unified-inbox__more" {{on "click" this.loadMore}}>
          {{i18n (themePrefix "unified_inbox.load_more")}}
        </button>
      {{/if}}
    </div>
  </template>
}

function eq(a, b) {
  return a === b;
}
