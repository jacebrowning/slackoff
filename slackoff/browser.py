import plistlib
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
