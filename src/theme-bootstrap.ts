// Applies the saved theme/locale before the app mounts, to avoid a flash of
// the wrong theme. Kept as a module (not inline) so the CSP can stay strict.
try {
  const savedTheme = localStorage.getItem("sakeenah.theme");
  document.documentElement.dataset.theme =
    savedTheme === "dark" ? "dark" : "light";
  if (localStorage.getItem("sakeenah.locale") === "en") {
    document.documentElement.lang = "en";
    document.documentElement.dir = "ltr";
  }
} catch {}
