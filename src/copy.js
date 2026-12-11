(() => {
  const { copyLabel, copyDone, copyError } = document.body.dataset;
  if (!copyLabel) return;

  const ICONS = {
    idle: '<rect x="5.5" y="1.5" width="9" height="9" rx="1.5"/><rect x="1.5" y="5.5" width="9" height="9" rx="1.5"/>',
    copied: '<path d="M3.5 8.5l3 3 6-7"/>',
    failed: '<path d="M4.5 4.5l7 7M11.5 4.5l-7 7"/>',
  };

  const live = document.createElement("p");
  live.className = "visually-hidden";
  live.setAttribute("role", "status");
  document.body.append(live);

  const announce = (text) => {
    clearTimeout(live.show);
    clearTimeout(live.clear);
    live.textContent = "";
    live.show = setTimeout(() => (live.textContent = text), 50);
    live.clear = setTimeout(() => (live.textContent = ""), 2050);
  };

  const show = (button, state) => {
    button.dataset.state = state;
    button.firstElementChild.innerHTML = ICONS[state];
    clearTimeout(button.timeout);
    button.timeout = setTimeout(() => {
      delete button.dataset.state;
      button.firstElementChild.innerHTML = ICONS.idle;
    }, 2000);
  };

  const copy = async (panel, button) => {
    try {
      await navigator.clipboard.writeText(panel.querySelector("code").textContent);
      show(button, "copied");
      announce(copyDone);
    } catch {
      show(button, "failed");
      announce(copyError);
    }
  };

  for (const panel of document.querySelectorAll(".command")) {
    const label = panel.querySelector(".command-label");
    const button = document.createElement("button");
    button.type = "button";
    button.className = "copy";
    button.setAttribute("aria-label", `${copyLabel} ${label.textContent.trim()}`);
    button.innerHTML = `<svg viewBox="0 0 16 16" aria-hidden="true">${ICONS.idle}</svg>`;
    button.addEventListener("click", (event) => {
      if (event.detail < 2) copy(panel, button);
    });
    label.after(button);

    panel.addEventListener("click", (event) => {
      if (event.target.closest(".copy") || event.detail > 1) return;
      const selection = document.getSelection();
      if (selection && !selection.isCollapsed &&
          (panel.contains(selection.anchorNode) || panel.contains(selection.focusNode))) return;
      copy(panel, button);
    });
  }
})();
