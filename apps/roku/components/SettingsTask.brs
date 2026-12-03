sub init()
    m.top.functionName = "runSettings"
end sub

sub runSettings()
    section = CreateObject("roRegistrySection", "SEBASPLAY")
    if m.top.operation = "load"
        savedUrl = section.Read("serverUrl")
        savedToken = section.Read("accessToken")
        if savedUrl = invalid or savedUrl = "" then savedUrl = SebasPlayDefaultServerUrl()
        if savedToken = invalid then savedToken = ""
        m.top.serverUrl = savedUrl
        m.top.accessToken = savedToken
        m.top.success = true
    else if m.top.operation = "save"
        url = m.top.serverUrl
        token = m.top.accessToken
        if url <> invalid and url <> "" and token <> invalid
            section.Write("serverUrl", url)
            section.Write("accessToken", token)
            m.top.success = section.Flush()
        else
            m.top.success = false
        end if
    end if
    m.top.settingsReady = true
end sub
