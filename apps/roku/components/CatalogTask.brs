sub init()
    m.top.functionName = "loadCatalog"
end sub

sub loadCatalog()
    root = CreateObject("roSGNode", "ContentNode")
    root.Title = "SEBAS PLAY"
    base = m.top.serverUrl
    token = m.top.accessToken

    if base = invalid or token = invalid or base = "" or token = "" then
        m.top.errorMessage = "Falta la dirección o el token de tu laptop."
        m.top.catalog = root
        return
    end if

    base = base.Trim()
    if Right(base, 1) = "/" then base = Left(base, Len(base) - 1)
    if Left(LCase(base), 7) <> "http://" and Left(LCase(base), 8) <> "https://" then
        m.top.errorMessage = "La dirección debe comenzar con http:// o https://"
        m.top.catalog = root
        return
    end if

    request = CreateObject("roUrlTransfer")
    request.SetCertificatesFile("common:/certs/ca-bundle.crt")
    request.InitClientCertificates()
    request.SetUrl(base + "/api/catalog?access_token=" + roUrlTransfer.Escape(token))
    request.AddHeader("Accept", "application/json")
    response = request.GetToString()

    if response = invalid or response = "" then
        m.top.errorMessage = "No hubo respuesta de la laptop. Revisa que esté encendida y en la misma Wi-Fi."
        m.top.catalog = root
        return
    end if

    parsed = ParseJson(response)
    if parsed = invalid then
        m.top.errorMessage = "La laptop respondió con datos que Roku no pudo interpretar."
        m.top.catalog = root
        return
    end if
    if parsed.error <> invalid then
        m.top.errorMessage = "Servidor: " + parsed.error
        m.top.catalog = root
        return
    end if
    if type(parsed.items) <> "roArray" then
        m.top.errorMessage = "La laptop no devolvió una biblioteca válida."
        m.top.catalog = root
        return
    end if

    row = root.CreateChild("ContentNode")
    row.Title = "Mi biblioteca"
    supported = 0
    for each entry in parsed.items
        fileName = ""
        if entry.file <> invalid then fileName = LCase(entry.file)
        if Right(fileName, 4) = ".mp4" or Right(fileName, 4) = ".m4v" or Right(fileName, 4) = ".mov"
            item = row.CreateChild("ContentNode")
            item.Title = entry.title
            item.Description = entry.file
            item.Url = entry.stream_url
            item.StreamFormat = "mp4"
            item.AddFields({ contentType: "movie", contentId: entry.id })
            supported = supported + 1
        end if
    end for

    if supported = 0 then
        m.top.errorMessage = "Conexión correcta, pero no hay videos MP4/M4V/MOV compatibles en la carpeta Peliculas."
    else
        m.top.errorMessage = "Conectado. Se cargaron " + supported.ToStr() + " videos desde tu laptop."
    end if
    m.top.catalog = root
end sub
