import DiscourseURL from "discourse/lib/url";
import { iconHTML } from "discourse/lib/icon-library";

const ITEM_NAME = "unified-inbox";

// The inbox section belongs to another theme component, and Discourse has no
// API to add links to someone else's section. So we insert a link styled like
// its siblings and re-insert it whenever the sidebar re-renders.
export function injectIntoInboxSection(api, { href, name, sectionName, position }) {
  const selector = `[data-section-name="${sectionName}"] ul.sidebar-section-content, [data-section-name="${sectionName}"] .sidebar-section-content`;

  const buildItem = () => {
    const li = document.createElement("li");
    li.className = "sidebar-section-link-wrapper";
    li.dataset.listItemName = ITEM_NAME;

    const a = document.createElement("a");
    a.className = "sidebar-section-link sidebar-row";
    a.dataset.linkName = ITEM_NAME;
    a.href = href;
    a.title = name;

    const prefix = document.createElement("span");
    prefix.className = "sidebar-section-link-prefix icon";
    prefix.innerHTML = iconHTML("inbox", { class: "prefix-icon" });

    const text = document.createElement("span");
    text.className = "sidebar-section-link-content-text";
    text.textContent = name;

    a.append(prefix, text);
    a.addEventListener("click", (e) => {
      if (e.metaKey || e.ctrlKey || e.shiftKey || e.button !== 0) {
        return;
      }
      e.preventDefault();
      DiscourseURL.routeTo(href);
    });
    li.append(a);
    return li;
  };

  const updateActive = () => {
    const a = document.querySelector(`[data-link-name="${ITEM_NAME}"]`);
    if (a) {
      const active = window.location.pathname.replace(/\/$/, "").endsWith("/messages/unified");
      a.classList.toggle("active", active);
    }
  };

  const ensure = () => {
    const list = document.querySelector(selector);
    if (!list || list.querySelector(`[data-list-item-name="${ITEM_NAME}"]`)) {
      return;
    }
    const item = buildItem();
    if (position === "top") {
      list.prepend(item);
    } else {
      list.append(item);
    }
    updateActive();
  };

  let scheduled = false;
  const observer = new MutationObserver(() => {
    if (scheduled) {
      return;
    }
    scheduled = true;
    requestAnimationFrame(() => {
      scheduled = false;
      ensure();
    });
  });

  const start = () => {
    observer.observe(document.body, { childList: true, subtree: true });
    ensure();
  };
  if (document.body) {
    start();
  } else {
    document.addEventListener("DOMContentLoaded", start, { once: true });
  }

  api.onPageChange(() => {
    ensure();
    updateActive();
  });
}
