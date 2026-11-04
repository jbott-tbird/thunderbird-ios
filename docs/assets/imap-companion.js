/* Local-file compatible navigation: no fetch, modules, libraries, or server required. */
(() => {
  "use strict";
  const root = document.documentElement;
  const topics = [...document.querySelectorAll(".topic")];
  const links = [...document.querySelectorAll(".topic-list a")];
  const cards = [...document.querySelectorAll(".topic-grid .nav-card")];
  const start = document.getElementById("start");
  const sidebar = document.getElementById("topic-sidebar");
  const search = document.getElementById("topic-search");
  const category = document.getElementById("category-filter");
  const menu = document.getElementById("menu-toggle");
  const theme = document.getElementById("theme-toggle");
  const index = new Map(topics.map(topic => [topic.id, {
    text: topic.textContent.toLowerCase(), category: topic.dataset.category
  }]));

  function filterTopics() {
    const words = search.value.toLowerCase().trim().split(/\s+/).filter(Boolean);
    let count = 0;
    links.forEach((link, i) => {
      const record = index.get(link.dataset.topic);
      const matches = (!category.value || record.category === category.value) && words.every(word => record.text.includes(word));
      link.parentElement.hidden = !matches;
      cards[i].hidden = !matches;
      if (matches) count++;
    });
    document.getElementById("search-status").textContent = `${count} of ${topics.length} topics`;
    document.getElementById("no-results").hidden = count !== 0;
  }

  function closeMenu() {
    sidebar.classList.remove("open");
    menu.setAttribute("aria-expanded", "false");
  }

  function route(focusHeading = false) {
    let hash;
    try { hash = decodeURIComponent(location.hash.slice(1)); } catch { hash = ""; }
    const target = document.getElementById(hash || "start");
    const topic = target?.closest(".topic");
    topics.forEach(item => item.classList.toggle("current-topic", item === topic));
    start.hidden = Boolean(topic);
    document.getElementById("route-error").hidden = !hash || Boolean(target);
    links.forEach(link => {
      if (link.dataset.topic === topic?.id) link.setAttribute("aria-current", "page");
      else link.removeAttribute("aria-current");
    });
    document.title = topic ? `${topic.querySelector("h2").textContent} · IMAP companion` : "IMAP companion · Thunderbird iOS";
    closeMenu();
    if (focusHeading && topic && target === topic) topic.querySelector("h2").focus({ preventScroll: true });
    requestAnimationFrame(() => {
      if (target && hash) target.scrollIntoView({ block: "start" });
      else window.scrollTo(0, 0);
    });
  }

  async function copy(text) {
    if (navigator.clipboard?.writeText) {
      try { await navigator.clipboard.writeText(text); return; } catch { /* File URLs may deny clipboard access. */ }
    }
    const field = document.createElement("textarea");
    field.value = text;
    field.style.cssText = "position:fixed;left:-9999px;top:0";
    document.body.append(field);
    field.select();
    const succeeded = document.execCommand("copy");
    field.remove();
    if (!succeeded) throw new Error("Clipboard unavailable");
  }

  document.querySelectorAll(".copy-wire, .copy-link").forEach(button => {
    button.addEventListener("click", async () => {
      const label = button.textContent;
      const text = button.matches(".copy-wire") ? button.parentElement.querySelector("code").textContent
        : `${location.href.split("#")[0]}#${button.closest(".topic").id}`;
      try { await copy(text); button.textContent = "Copied"; }
      catch { button.textContent = "Select text to copy"; }
      setTimeout(() => { button.textContent = label; }, 2200);
      button.focus();
    });
  });

  function syncTheme() { theme.setAttribute("aria-pressed", String(root.classList.contains("dark"))); }
  try {
    const saved = localStorage.getItem("tb-docs-theme");
    if (saved === "dark" || (!saved && matchMedia("(prefers-color-scheme: dark)").matches)) root.classList.add("dark");
  } catch { /* Storage is optional for a file opened directly from disk. */ }
  syncTheme();
  theme.addEventListener("click", () => {
    root.classList.toggle("dark");
    try { localStorage.setItem("tb-docs-theme", root.classList.contains("dark") ? "dark" : "light"); } catch { /* Optional preference. */ }
    syncTheme();
  });
  menu.addEventListener("click", () => {
    const open = sidebar.classList.toggle("open");
    menu.setAttribute("aria-expanded", String(open));
    if (open) search.focus();
  });
  search.addEventListener("input", filterTopics);
  category.addEventListener("change", filterTopics);
  document.addEventListener("keydown", event => {
    if (event.key === "/" && !event.ctrlKey && !event.metaKey && !event.altKey && !event.target.closest("input,textarea,select,[contenteditable]")) {
      event.preventDefault();
      sidebar.classList.add("open");
      menu.setAttribute("aria-expanded", "true");
      search.focus();
    }
    if (event.key === "Escape") {
      if (document.activeElement === search && search.value) { search.value = ""; filterTopics(); }
      else closeMenu();
    }
  });
  window.addEventListener("hashchange", () => route(true));
  filterTopics();
  root.classList.add("enhanced");
  route();
})();
