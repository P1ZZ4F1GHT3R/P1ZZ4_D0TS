// Enables custom stylesheets (chrome/userChrome.css) for Zen Browser.
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// Zen ships with Firefox lightweight-theme (Theme API) support disabled, so
// themes applied by Pywalfox never reach the Zen-exclusive surfaces. Turn
// support back on; the wallpaper-driven --lwt-* variables then update live.
user_pref("zen.theme.disable-lightweight", false);
