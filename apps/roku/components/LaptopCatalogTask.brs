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
    if Right(base, 1) = "/" then base = Left(base, Len(base) - 1)
    if not LCase(base).StartsWith("http://") and not LCase(base).StartsWith("https://")
        base = "http://" + base
    end if

    request = CreateObject("roUrlTransfer")
    request.SetCertificatesFile("common:/certs/ca-bundle.crt")
    request.InitClientCertificates()
    request.SetUrl(base + "/api/catalog?access_token=" + roUrlTransfer.Escape(token.Trim()))
    request.AddHeader("Accept", "application/json")
    response = request.GetToString()

    if response = invalid or response = ""
        m.top.errorMessage = "No hubo respuesta de la laptop."
        m.top.catalog = root
        return
    end if

    parsed = ParseJson(response)
    if parsed = invalid or type(parsed.items) <> "roArray"
        m.top.errorMessage = "La laptop devolvió una biblioteca no válida."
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

    if supported = 0 then m.top.errorMessage = "No se encontraron videos compatibles en la laptop."
    m.top.catalog = root
end sub