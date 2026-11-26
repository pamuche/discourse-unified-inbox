import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import ConditionalLoadingSpinner from "discourse/components/conditional-loading-spinner";
import EmptyState from "discourse/components/empty-state";
import LoadMore from "discourse/components/load-more";
import List from "discourse/components/topic-list/list";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import TopicList from "discourse/models/topic-list";
import { i18n } from "discourse-i18n";

// Merges the personal inbox and all group inboxes into one core topic list.
// Each group inbox a message comes from is added to the topic's
// participant_groups, so core renders it as the usual group tag.
export default class UnifiedInboxList extends Component {
  @service store;

  @tracked topics = [];
  @tracked loading = false;
  @tracked loaded = false;
  sources = [];
  byId = new Map();

  constructor() {
    super(...arguments);
    const u = encodeURIComponent(this.args.username);
    if (settings.include_personal_inbox) {
      this.sources.push({
        group: null,
        next: `/topics/private-messages/${u}.json`,
      });
    }
    for (const g of this.args.groups || []) {
      this.sources.push({
        group: g.name,
        next: `/topics/private-messages-group/${u}/${encodeURIComponent(g.name)}.json`,
      });
    }
    this.loadMore();
  }

  get canLoadMore() {
    return this.sources.some((s) => s.next);
  }

  toJsonUrl(url) {
    // more_topics_url looks like "/topics/private-messages/user?page=1"
    const [path, query] = url.split("?");
    const p = path.endsWith(".json") ? path : `${path}.json`;
    return query ? `${p}?${query}` : p;
  }

  @action
  async loadMore() {
    if (this.loading || (this.loaded && !this.canLoadMore)) {
      return;
    }
    this.loading = true;
    try {
      const pending = this.sources.filter((s) => s.next);
      const results = await Promise.all(
        pending.map((s) =>
          ajax(this.toJsonUrl(s.next))
            .then((r) => [s, r])
            .catch(() => [s, null])
        )
      );

      for (const [source, res] of results) {
        source.next = null;
        if (!res?.topic_list) {
          continue;
        }
        const models = TopicList.topicsFrom(this.store, res) || [];
        for (const t of models) {
          let topic = this.byId.get(t.id);
          if (!topic) {
            topic = t;
            this.byId.set(t.id, topic);
          }
          if (source.group) {
            const groups = topic.participant_groups || [];
            if (!groups.includes(source.group)) {
              topic.set("participant_groups", [...groups, source.group]);
            }
          }
        }
        if (res.topic_list.more_topics_url && models.length) {
          source.next = res.topic_list.more_topics_url;
        }
      }

      this.topics = [...this.byId.values()].sort(
        (a, b) =>
          new Date(b.bumped_at || b.last_posted_at) -
          new Date(a.bumped_at || a.last_posted_at)
      );
    } catch (e) {
      popupAjaxError(e);
    } finally {
      this.loading = false;
      this.loaded = true;
    }
  }

  <template>
    {{#if this.loaded}}
      {{#if this.topics.length}}
        <LoadMore
          @action={{this.loadMore}}
          @enabled={{this.canLoadMore}}
          @isLoading={{this.loading}}
          class="paginated-topics-list unified-inbox"
        >
          <List @topics={{this.topics}} @showPosters={{true}} />
          <ConditionalLoadingSpinner @condition={{this.loading}} />
        </LoadMore>
      {{else}}
        <EmptyState
          @title={{i18n (themePrefix "unified_inbox.empty")}}
          @body=""
        />
      {{/if}}
    {{else}}
      <ConditionalLoadingSpinner @condition={{true}} />
    {{/if}}
  </template>
}
