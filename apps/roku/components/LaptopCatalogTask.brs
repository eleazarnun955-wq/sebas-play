sub init()
    m.top.functionName = "loadLaptopCatalog"
end sub

sub loadLaptopCatalog()
    root = CreateObject("roSGNode", "ContentNode")
    root.Title = "Biblioteca de mi laptop"
    base = m.top.serverUrl
    token = m.top.accessToken

    if base = invalid or token = invalid or base = "" or token = ""
        m.top.errorMessage = "Faltan los datos de conexión de la laptop."
        m.top.catalog = root
        return
    end if

    base = base.Trim()
    while Right(base, 1) = "/"
        base = Left(base, Len(base) - 1)
    end while
    if not LCase(base).StartsWith("http://") and not LCase(base).StartsWith("https://")
        base = "http://" + base
    end if

    ' La API del servidor valida el token mediante Authorization: Bearer.
    ' No enviar el token en la URL evita exponerlo en historiales y registros.
    request = CreateObject("roUrlTransfer")
    request.SetCertificatesFile("common:/certs/ca-bundle.crt")
    request.InitClientCertificates()
    request.SetConnectionTimeout(10)
    request.SetUrl(base + "/api/catalog")
    request.AddHeader("Accept", "application/json")
    request.AddHeader("Authorization", "Bearer " + token.Trim())
    response = request.GetToString()
    responseCode = request.GetResponseCode()

    if response = invalid or response = ""
        reason = request.GetFailureReason()
        if reason = invalid or reason = "" then reason = "No hubo respuesta de la laptop."
        m.top.errorMessage = "No se pudo contactar la laptop: " + reason
        m.top.catalog = root
        return
    end if

    parsed = ParseJson(response)
    if responseCode <> 200
        message = "La laptop rechazó la conexión (HTTP " + Str(responseCode).Trim() + "). Revisa el token."
        if parsed <> invalid and parsed.error <> invalid then message = parsed.error
        m.top.errorMessage = message
        m.top.catalog = root
        return
    end if

    if parsed = invalid or type(parsed.items) <> "roArray"
        m.top.errorMessage = "La laptop respondió, pero el catálogo no tiene un formato válido."
        m.top.catalog = root
        return
    end if

    row = root.CreateChild("ContentNode")
    row.Title = "Mi laptop"
    supported = 0
    for each entry in parsed.items
        fileName = ""
        if entry.file <> invalid then fileName = LCase(entry.file)
        if Right(fileName, 4) = ".mp4" or Right(fileName, 4) = ".m4v" or Right(fileName, 4) = ".mov" or Right(fileName, 5) = ".webm"
            if entry.stream_url <> invalid and entry.stream_url <> ""
                item = row.CreateChild("ContentNode")
                if entry.title <> invalid then item.Title = entry.title
                item.Description = fileName
                item.Url = entry.stream_url
                item.StreamFormat = "mp4"
                item.AddFields({ contentType: "movie", contentId: entry.id })
                supported = supported + 1
            end if
        end if
    end for

    if supported = 0 then m.top.errorMessage = "La laptop se conectó, pero no encontró videos compatibles."
    m.top.catalog = root
end sub
