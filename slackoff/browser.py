import json
import plistlib
import subprocess
import time
from pathlib import Path

import log

from . import script

FUNCTIONS = Path(__file__).parent / "browser.applescript"
PREFERENCES = (
    Path.home()
    / "Library"
    / "Preferences"
    / "com.apple.LaunchServices/com.apple.launchservices.secure.plist"
)
CHROME_ROOT = Path.home() / "Library/Application Support/Google/Chrome"
POPUP_ALLOW_ORIGINS = (
    "https://app.slack.com:443,*",
    "https://[*.]slack.com:443,*",
    "http://[*.]slack.com:80,*",
)

NAMES = {
    "com.apple.safari": "Safari",
    "com.google.chrome": "Google Chrome",
    "org.mozilla.firefox": "Firefox",
}
DEFAULT = NAMES["com.google.chrome"]


def detect(data: dict | None = None) -> str:
    if data is None:
        if PREFERENCES.exists():
            with PREFERENCES.open("rb") as fp:
                data = plistlib.load(fp)
        else:
            log.debug(f"File not found: {PREFERENCES}")
            data = {}

    for handler in data.get("LSHandlers", []):
        if handler.get("LSHandlerURLScheme") == "http":
            role = handler["LSHandlerRoleAll"]
            name = NAMES[role]
            log.debug(f"Detected default browser: {name}")
            return name

    log.warn("Unable to determine the default browser")
    return DEFAULT


def close(name: str = "") -> bool:
    replacements = {DEFAULT: name or detect()}
    return script.call(FUNCTIONS, "close()", replacements)


def click_open(name: str = "") -> str:
    """Click Chrome's protocol dialog or pop-up blocked UI.

    Returns one of: "open", "link", "allowed", or "".
    """
    replacements = {DEFAULT: name or detect()}
    code, output = script.run(
        FUNCTIONS, "clickOpen()", replacements, show_error=False
    )
    if code != 0:
        return ""
    value = output.strip().strip('"')
    return "" if value in {"", "false", "missing value"} else value


def open_launch_url(name: str = "") -> bool:
    """Find a slack:// or z-app handoff URL on the page and open it directly."""
    replacements = {DEFAULT: name or detect()}
    return script.call(FUNCTIONS, "openLaunchURL()", replacements, show_error=False)


def reload_slack_tabs(name: str = "") -> bool:
    """Reload Slack tabs after pop-ups have been allowed."""
    replacements = {DEFAULT: name or detect()}
    return script.call(FUNCTIONS, "reloadSlackTabs()", replacements, show_error=False)


def allow_slack_popups(profile: str | None = None) -> bool:
    """Persistently allow Slack pop-ups/redirects in the Chrome profile prefs."""
    profile_dir = CHROME_ROOT / (profile or "Default")
    prefs_path = profile_dir / "Preferences"
    if not prefs_path.exists():
        log.debug(f"Chrome preferences not found: {prefs_path}")
        return False

    try:
        data = json.loads(prefs_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        log.debug(f"Unable to read Chrome preferences: {exc}")
        return False

    popups = (
        data.setdefault("profile", {})
        .setdefault("content_settings", {})
        .setdefault("exceptions", {})
        .setdefault("popups", {})
    )
    changed = False
    for origin in POPUP_ALLOW_ORIGINS:
        current = popups.get(origin) or {}
        if current.get("setting") != 1:
            popups[origin] = {
                "setting": 1,
                "last_modified": str(int(time.time() * 1e7)),
            }
            changed = True

    if not changed:
        log.debug("Chrome already allows Slack pop-ups")
        return True

    try:
        prefs_path.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    except OSError as exc:
        log.debug(f"Unable to write Chrome preferences: {exc}")
        return False

    log.debug(f"Allowed Slack pop-ups in {prefs_path}")

    # Also set the macOS Chrome policy key (survives profile Preference flushes).
    try:
        subprocess.run(
            [
                "defaults",
                "write",
                "com.google.Chrome",
                "PopupsAllowedForUrls",
                "-array",
                "https://app.slack.com",
                "https://[*.]slack.com",
                "http://[*.]slack.com",
            ],
            check=False,
            capture_output=True,
        )
    except OSError as exc:
        log.debug(f"Unable to write Chrome pop-up policy: {exc}")

    return True


def assist_launch(name: str = "", *, allow_reload: bool = True) -> bool:
    """Try every automated path to finish the Slack desktop handoff."""
    opened = open_launch_url(name=name)
    action = click_open(name=name)
    if action == "allowed" and allow_reload:
        # Allowing only helps the next window.open; reload to re-fire it.
        reload_slack_tabs(name=name)
        time.sleep(0.8)
        opened = open_launch_url(name=name) or opened
    return opened or bool(action)
