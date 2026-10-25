(function () {
  var body = document.body;
  var nav = document.getElementById("docs-nav");
  var search = document.getElementById("docs-search");
  var button = document.querySelector(".menu-button");
  var backdrop = document.querySelector(".docs-backdrop");
  var empty = nav.querySelector(".nav-empty [data-i18n]");
  var outside = [document.querySelector(".docs-main"), document.querySelector("footer.site")];
  var narrow = window.matchMedia("(max-width: 960px)");

  function plain(text) {
    return text.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().trim();
  }

  function setOpen(open, restoreFocus) {
    body.classList.toggle("nav-open", open);
    outside.forEach(function (element) { if (element) element.inert = open; });
    button.setAttribute("aria-expanded", String(open));
    backdrop.hidden = !open;
    if (!open && restoreFocus) button.focus();
  }

  function filter() {
    var query = plain(search.value);
    var visible = 0;
    Array.prototype.forEach.call(nav.querySelectorAll(".nav-group"), function (group) {
      var title = plain(group.querySelector(".nav-group-title").textContent);
      var shown = 0;
      Array.prototype.forEach.call(group.querySelectorAll("li"), function (item) {
        var match = !query || plain(item.textContent).indexOf(query) >= 0 || title.indexOf(query) >= 0;
        item.hidden = !match;
        if (match) shown += 1;
      });
      group.hidden = shown === 0;
      visible += shown;
    });
    empty.hidden = visible > 0;
    if (query && narrow.matches && !body.classList.contains("nav-open")) setOpen(true, false);
  }

  function firstVisibleLink() {
    var links = nav.querySelectorAll("li:not([hidden]) a");
    for (var i = 0; i < links.length; i++) {
      if (!links[i].closest("[hidden]")) return links[i];
    }
    return null;
  }

  search.addEventListener("input", filter);
  search.addEventListener("keydown", function (event) {
    if (event.key === "Enter") {
      var link = firstVisibleLink();
      if (link) {
        event.preventDefault();
        link.click();
      }
    } else if (event.key === "Escape" && search.value) {
      event.stopPropagation();
      search.value = "";
      filter();
    } else if (event.key === "ArrowDown") {
      var first = firstVisibleLink();
      if (first) {
        event.preventDefault();
        first.focus();
      }
    }
  });

  button.addEventListener("click", function () {
    var open = !body.classList.contains("nav-open");
    setOpen(open, !open);
    if (open) {
      var current = nav.querySelector('a[aria-current="page"]') || firstVisibleLink();
      if (current) current.focus();
    }
  });

  backdrop.addEventListener("click", function () { setOpen(false, true); });

  nav.addEventListener("click", function (event) {
    if (event.target.closest("a") && narrow.matches) setOpen(false, false);
  });

  document.addEventListener("keydown", function (event) {
    if (event.key === "Escape" && body.classList.contains("nav-open")) {
      setOpen(false, true);
      return;
    }
    var typing = /^(INPUT|TEXTAREA|SELECT)$/.test(document.activeElement.tagName) || document.activeElement.isContentEditable;
    var slash = event.key === "/" && !typing && !event.metaKey && !event.ctrlKey && !event.altKey;
    var commandK = event.key.toLowerCase() === "k" && (event.metaKey || event.ctrlKey) && !event.altKey && !event.shiftKey;
    if (slash || commandK) {
      event.preventDefault();
      search.focus();
      search.select();
    }
  });

  narrow.addEventListener("change", function (event) {
    if (!event.matches) setOpen(false, false);
  });

  var current = nav.querySelector('a[aria-current="page"]');
  if (current && !narrow.matches) current.scrollIntoView({ block: "nearest" });

  var headings = Array.prototype.slice.call(document.querySelectorAll(".docs-article h2[id]"));
  var tocLinks = {};
  Array.prototype.forEach.call(document.querySelectorAll(".toc a"), function (link) {
    tocLinks[link.getAttribute("href").slice(1)] = link;
  });

  var pending = false;
  function highlight() {
    pending = false;
    var offset = 120;
    var active = headings.length ? headings[0].id : null;
    headings.forEach(function (heading) {
      if (heading.getBoundingClientRect().top - offset <= 0) active = heading.id;
    });
    if (window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 2 && headings.length) {
      active = headings[headings.length - 1].id;
    }
    Object.keys(tocLinks).forEach(function (id) {
      if (id === active) tocLinks[id].setAttribute("aria-current", "true");
      else tocLinks[id].removeAttribute("aria-current");
    });
  }

  if (headings.length) {
    window.addEventListener("scroll", function () {
      if (pending) return;
      pending = true;
      window.requestAnimationFrame(highlight);
    }, { passive: true });
    highlight();
  }
})();
