# pylint: disable=redefined-outer-name,unused-variable,expression-not-assigned,singleton-comparison

from slackoff import browser


def describe_detect():
    def it_returns_browser_name(expect):
        expect(browser.detect()) != ""

    def it_defaults_to_google_chrome(expect):
        expect(browser.detect({})) == "Google Chrome"


def describe_close():
    def it_handles_unknown_browsers(expect):
        expect(browser.close("Foobar")) == False


def describe_click_open():
    def it_handles_unknown_browsers(expect):
        expect(browser.click_open("Foobar")) == ""


def describe_open_launch_url():
    def it_handles_unknown_browsers(expect):
        expect(browser.open_launch_url("Foobar")) == False


def describe_assist_launch():
    def it_handles_unknown_browsers(expect):
        expect(browser.assist_launch("Foobar")) == False


def describe_allow_slack_popups():
    def it_returns_bool(expect):
        expect(isinstance(browser.allow_slack_popups("missing-profile"), bool)) == True
