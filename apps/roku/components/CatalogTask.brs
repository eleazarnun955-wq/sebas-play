sub init()
    m.top.functionName = "loadCatalog"
end sub

sub loadCatalog()
    root = CreateObject("roSGNode", "ContentNode")
    root.title = "SEBAS PLAY"

    baseUrl = Trim(m.top.serverUrl)
    token = Trim(m.top.accessToken)
    if baseUrl = "" or token = ""
        m.top.errorMessage = "Configura la dirección y el token de tu laptop."
        m.top.catalog = root
        return
    end if

    if Right(baseUrl, 1) = "/" then baseUrl = Left(baseUrl, Len(baseUrl) - 1)
    if LCase(Left(baseUrl, 7)) <> "http://" and LCase(Left(baseUrl, 8)) <> "https://"
        m.top.errorMessage = "La dirección debe comenzar con http:// o https://."
        m.top.catalog = root
        return
    end if

    request = CreateObject("roUrlTransfer")
    request.SetConnectionTimeout(8)
    request.SetMinimumTransferRate(1, 10)
    request.SetUrl(baseUrl + "/api/catalog")
    request.AddHeader("Authorization", "Bearer " + token)
    request.AddHeader("Accept", "application/json")

    response = request.GetToString()
    statusCode = request.GetResponseCode()
    if response = invalid or response = ""
        reason = request.GetFailureReason()
        if reason = invalid or reason = "" then reason = "la laptop no respondió"
        m.top.errorMessage = "No se pudo conectar con tu laptop: " + reason + ". Revisa que esté encendida y en la misma Wi-Fi."
        m.top.catalog = root
        return
    end if

    if statusCode = 401 or statusCode = 403
        m.top.errorMessage = "El token no es correcto. Pulsa Configurar conexión para volver a introducirlo."
        m.top.catalog = root
        return
    end if
    if statusCode < 200 or statusCode >= 300
        m.top.errorMessage = "El servidor de tu laptop respondió HTTP " + statusCode.ToStr() + "."
        m.top.catalog = root
        return
    end if

    parsed = ParseJson(response)
    if parsed = invalid or type(parsed) <> "roAssociativeArray" or parsed.items = invalid or type(parsed.items) <> "roArray"
        m.top.errorMessage = "La laptop respondió, pero el formato del catálogo no es válido."
        m.top.catalog = root
        return
    end if

    section = CreateObject("roSGNode", "ContentNode")
    section.Title = "Mi laptop"
    for each entry in parsed.items
        streamUrl = safeString(entry.stream_url)
        if streamUrl <> ""
            item = section.CreateChild("ContentNode")
            item.Title = safeString(entry.title)
            if item.Title = "" then item.Title = safeString(entry.file)
            item.Description = safeString(entry.file)
            item.Url = streamUrl
            item.AddFields({ contentType: "movie", contentId: safeString(entry.id) })
        end if
    end for

    if section.GetChildCount() > 0
        root.AppendChild(section)
        m.top.errorMessage = ""
    else
        m.top.errorMessage = "La carpeta de tu laptop todavía no contiene videos compatibles (MP4, M4V, MOV o WebM)."
    end if
    m.top.catalog = root
end sub

function safeString(value as dynamic) as string
    if value = invalid then return ""
    return value.ToStr()
end function
