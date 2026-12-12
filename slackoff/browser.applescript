on close()
    tell application "Google Chrome"
        -- Legacy title matches from older Slack SSO pages.
        close every tab of window 1 whose title is equal to "Login | Slack"
        close every tab of window 1 whose title is equal to "Redirecting… | Slack"
        -- Current SSO / desktop-handoff URLs (titles vary by workspace).
        repeat with w in windows
            try
                close (every tab of w whose URL contains "slack.com/ssb/")
            end try
        end repeat
    end tell
end close

on clickOpen()
    -- Returns: "open" | "link" | "allowed" | "false"
    tell application "System Events"
        tell process "Google Chrome"
            set frontmost to true
            delay 0.1

            -- Protocol-handler dialog ("Open Slack?").
            repeat with w in windows
                try
                    if exists (button "Open" of sheet 1 of w) then
                        click button "Open" of sheet 1 of w
                        return "open"
                    end if
                end try
                try
                    if exists (button "Open" of w) then
                        click button "Open" of w
                        return "open"
                    end if
                end try
            end repeat

            set uiElems to entire contents of front window

            -- Address-bar "Pop-up blocked" icon — bubble is closed until this is clicked.
            set openedBubble to false
            repeat with el in uiElems
                try
                    set label to ""
                    try
                        set label to label & (name of el as string)
                    end try
                    try
                        set label to label & " " & (description of el as string)
                    end try
                    if (label contains "op-up" or label contains "opup") and (label contains "lock" or label contains "Blocked" or label contains "blocked") then
                        click el
                        set openedBubble to true
                        delay 0.6
                        exit repeat
                    end if
                end try
            end repeat

            if openedBubble then
                set uiElems to entire contents of front window
            end if

            -- Click a blocked Slack handoff link inside the bubble.
            repeat with el in uiElems
                try
                    set label to ""
                    try
                        set label to label & (name of el as string)
                    end try
                    try
                        set label to label & " " & (description of el as string)
                    end try
                    if label contains "z-app" or label contains "slack://" or label contains "slack.com/" then
                        click el
                        return "link"
                    end if
                end try
            end repeat

            -- Persistently allow pop-ups for future attempts.
            repeat with el in uiElems
                try
                    set label to ""
                    try
                        set label to label & (name of el as string)
                    end try
                    try
                        set label to label & " " & (description of el as string)
                    end try
                    if label contains "Always allow pop-ups" or label contains "Always allow popups" then
                        click el
                        delay 0.2
                        try
                            click button "Done" of front window
                        end try
                        return "allowed"
                    end if
                end try
            end repeat
        end tell
    end tell
    return "false"
end clickOpen

on openLaunchURL()
    -- Find a Slack desktop handoff URL on any tab and open it without window.open().
    tell application "Google Chrome"
        repeat with w in windows
            repeat with t in tabs of w
                try
                    execute t javascript "(function(){if(window.__slackoff_hooked)return; window.__slackoff_hooked=true; window.__slackoff_urls=[]; window.open=function(u){if(u)window.__slackoff_urls.push(String(u)); return null;};})()"
                    set launchURL to execute t javascript "(function(){function pick(urls){for(var i=0;i<urls.length;i++){var u=urls[i]; if(!u)continue; u=String(u); if(u.indexOf('slack://')===0)return u; if(u.indexOf('z-app-')!==-1)return u;} return '';} var urls=(window.__slackoff_urls||[]).slice(); document.querySelectorAll('a[href],area[href]').forEach(function(a){urls.push(a.href);}); var html=document.documentElement?document.documentElement.innerHTML:''; (html.match(/slack:\\/\\/[^\\\"'\\s<>]+/g)||[]).forEach(function(u){urls.push(u);}); (html.match(/https?:\\/\\/[^\\\"'\\s<>]*z-app-[^\\\"'\\s<>]*/g)||[]).forEach(function(u){urls.push(u);}); (html.match(/\\/z-app-[^\\\"'\\s<>]+/g)||[]).forEach(function(u){urls.push((location.origin||'')+u);}); return pick(urls);})()"
                    if launchURL is not missing value and launchURL is not "" then
                        if launchURL starts with "slack://" then
                            do shell script "open " & quoted form of launchURL
                        else if launchURL starts with "/" then
                            set origin to execute t javascript "location.origin"
                            set URL of t to (origin & launchURL)
                        else
                            set URL of t to launchURL
                        end if
                        return true
                    end if
                end try
            end repeat
        end repeat
    end tell
    return false
end openLaunchURL

on reloadSlackTabs()
    tell application "Google Chrome"
        repeat with w in windows
            repeat with t in tabs of w
                try
                    set tabURL to URL of t
                    if tabURL contains "slack.com" then
                        reload t
                    end if
                end try
            end repeat
        end repeat
    end tell
    return true
end reloadSlackTabs
