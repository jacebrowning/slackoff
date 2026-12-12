on activate()
    tell application "Slack" to activate
    -- Wait for a cold launch before touching the menu bar.
    repeat 40 times
        try
            tell application "System Events"
                tell process "Slack"
                    if exists menu bar item "Go" of menu bar 1 then
                        click menu item "Switch to Channel" of menu 1 of menu bar item "Go" of menu bar 1
                        tell application "Slack" to activate
                        return true
                    end if
                end tell
            end tell
        end try
        delay 0.25
    end repeat
    error "Slack did not become ready"
end activate

on ready(workspace)
    tell application "System Events"
        tell its process "Slack"
            get name of menu item workspace of menu 1 of menu item "Workspace" of menu 1 of menu bar item "File" of menu bar 1
        end tell
    end tell
end ready

on signin(workspace, profileName)
    if profileName is not "" then
        do shell script "open -na 'Google Chrome' --args --profile-directory=" & quoted form of profileName
        delay 2
    end if
    tell application "System Events"
        tell its process "Slack"
            click menu item "Sign in to Another Workspace…" of menu 1 of menu item "Workspace" of menu 1 of menu bar item "File" of menu bar 1
        end tell
    end tell
    delay 1
    tell application "Google Chrome" to activate
    tell application "Google Chrome"
        tell active tab of front window
            delay 1
            execute javascript "document.evaluate('//div[text()=\"" & workspace & "\"]', document).iterateNext().click();"
            delay 1
            -- Capture handoff URLs even across the redirect navigation that follows.
            execute javascript "(function(){if(window.__slackoff_hooked)return; window.__slackoff_hooked=true; window.__slackoff_urls=[]; window.open=function(u){if(u)window.__slackoff_urls.push(String(u)); return null;};})()"
            execute javascript "document.querySelectorAll('[data-qa=\"ssb_multi_select_open_workspaces\"]')[0].click();"
        end tell
        -- The open-workspaces click usually navigates; race to hook window.open on the new page
        -- before Slack's onload popup runs, then open any captured/found handoff URL ourselves.
        set launchURL to ""
        repeat 25 times
            delay 0.1
            try
                tell active tab of front window
                    execute javascript "(function(){if(window.__slackoff_hooked)return; window.__slackoff_hooked=true; window.__slackoff_urls=[]; window.open=function(u){if(u)window.__slackoff_urls.push(String(u)); return null;};})()"
                    set launchURL to execute javascript "(function(){function pick(urls){for(var i=0;i<urls.length;i++){var u=urls[i]; if(!u)continue; u=String(u); if(u.indexOf('slack://')===0)return u; if(u.indexOf('z-app-')!==-1)return u;} return '';} var urls=(window.__slackoff_urls||[]).slice(); document.querySelectorAll('a[href]').forEach(function(a){urls.push(a.href);}); var html=document.documentElement?document.documentElement.innerHTML:''; (html.match(/slack:\\/\\/[^\\\"'\\s<>]+/g)||[]).forEach(function(u){urls.push(u);}); (html.match(/https?:\\/\\/[^\\\"'\\s<>]*z-app-[^\\\"'\\s<>]*/g)||[]).forEach(function(u){urls.push(u);}); (html.match(/\\/z-app-[^\\\"'\\s<>]+/g)||[]).forEach(function(u){urls.push((location.origin||'')+u);}); return pick(urls);})()"
                end tell
                if launchURL is not missing value and launchURL is not "" then
                    exit repeat
                end if
            end try
        end repeat
        if launchURL is not missing value and launchURL is not "" then
            if launchURL starts with "slack://" then
                do shell script "open " & quoted form of launchURL
            else
                set URL of active tab of front window to launchURL
            end if
        end if
    end tell
    return true
end signin

on signout(workspace)
    tell application "System Events"
        tell its process "Slack"
            click menu item workspace of menu 1 of menu item "Sign Out" of menu 1 of menu bar item "Slack" of menu bar 1
        end tell
    end tell
    delay 3
    set closeTab to "Sign out | " & workspace & " Slack" as string
    tell application "Google Chrome"
        close every tab of window 1 whose title is equal to closeTab
    end tell
    tell application "Slack" to activate
end signout

on mute(workspace, channel)
    tell application "System Events"
        tell process "Slack"
            set frontmost to true
            delay 1
            -- Find channel
            keystroke "k" using {command down}
            delay 1
            keystroke channel
            delay 1
            key code 36 -- Press Enter
            delay 1
            -- Mute channel
            keystroke "/"
            delay 1
            keystroke "mute"
            delay 1
            key code 36 -- Press Enter
        end tell
    end tell
end mute

on unmute(workspace, channel)
    tell application "System Events"
        tell process "Slack"
            set frontmost to true
            delay 1
            -- Find channel
            keystroke "k" using {command down}
            delay 1
            keystroke channel
            delay 1
            key code 36 -- Press Enter
            delay 1
            -- Mute channel
            keystroke "/"
            delay 1
            keystroke "unmute"
            delay 1
            key code 36 -- Press Enter
        end tell
    end tell
end unmute
