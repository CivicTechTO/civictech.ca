/*!
 * Minimal theme switcher
 *
 * Pico.css - https://picocss.com
 * Copyright 2019-2024 - Licensed under MIT
 *
 * The saved choice is first applied by the inline script in
 * layouts/baseof.html, before the page paints. This file wires up the footer
 * buttons and keeps their aria-pressed state in sync.
 */

const themeSwitcher = {
  // Config
  _scheme: "auto",
  schemes: ["auto", "light", "dark"],
  buttonsTarget: "button[data-theme-switcher]",
  buttonAttribute: "data-theme-switcher",
  rootAttribute: "data-theme",
  localStorageKey: "picoPreferredColorScheme", // also used in layouts/baseof.html

  // Init
  init() {
    this.scheme = this.schemeFromLocalStorage;
    this.initSwitchers();
  },

  // Get color scheme from local storage.
  // Reading localStorage throws when storage is blocked, so guard it.
  get schemeFromLocalStorage() {
    try {
      return window.localStorage.getItem(this.localStorageKey);
    } catch {
      return null;
    }
  },

  // Init switchers
  initSwitchers() {
    this.buttons.forEach((button) => {
      button.addEventListener("click", () => {
        this.scheme = button.getAttribute(this.buttonAttribute);
        this.schemeToLocalStorage();
      });
    });
  },

  get buttons() {
    return document.querySelectorAll(this.buttonsTarget);
  },

  // Set scheme
  // "auto" is kept as is, so the site keeps following the OS theme.
  // Anything unknown (or nothing saved) falls back to "auto".
  set scheme(scheme) {
    this._scheme = this.schemes.includes(scheme) ? scheme : "auto";
    this.applyScheme();
    this.updateButtons();
  },

  // Get scheme
  get scheme() {
    return this._scheme;
  },

  // Apply scheme
  // With no data-theme attribute, Pico applies prefers-color-scheme itself.
  applyScheme() {
    const root = document.documentElement;
    if (this.scheme == "auto") {
      root.removeAttribute(this.rootAttribute);
    } else {
      root.setAttribute(this.rootAttribute, this.scheme);
    }
  },

  // Mark the active option for assistive technology and for the CSS
  updateButtons() {
    this.buttons.forEach((button) => {
      const active = button.getAttribute(this.buttonAttribute) == this.scheme;
      button.setAttribute("aria-pressed", active ? "true" : "false");
    });
  },

  // Store scheme to local storage.
  // Writing throws when storage is blocked or full; the theme still applies
  // to this page, it just isn't remembered.
  schemeToLocalStorage() {
    try {
      window.localStorage.setItem(this.localStorageKey, this.scheme);
    } catch {
      // Storage unavailable
    }
  },
};

// Init
themeSwitcher.init();
