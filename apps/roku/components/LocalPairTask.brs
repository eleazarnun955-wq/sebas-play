sub init()
    m.top.functionName = "pairWithLaptop"
end sub

sub pairWithLaptop()
    baseUrl = Trim(safeString(m.top.serverUrl))
    if Right(baseUrl, 1) = "/" then baseUrl = Left(baseUrl, Len(baseUrl) - 1)
    code = Trim(safeString(m.top.pairCode))
    if baseUrl = "" or code = ""
        m.top.errorMessage = "Falta la dirección de la laptop o el código."
        return
    end if

    transfer = CreateObject("roUrlTransfer")
    transfer.SetUrl(baseUrl + "/api/roku/pair")
    transfer.SetMinimumTransferRate(1, 5)
    transfer.AddHeader("Content-Type", "application/json")
    transfer.AddHeader("Accept", "application/json")
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)
    body = FormatJson({ code: code })
    if not transfer.AsyncPostFromString(body)
        m.top.errorMessage = "No se pudo iniciar la conexión con la laptop."
        return
    end if
    event = Wait(8000, port)
    if event = invalid
        transfer.AsyncCancel()
        m.top.errorMessage = "La laptop no respondió en 8 segundos. Revisa que siga encendida y en la misma red."
        return
    end if
    responseCode = event.GetResponseCode()
    response = event.GetString()
    if responseCode <> 200
        m.top.errorMessage = "La laptop rechazó la vinculación (HTTP " + responseCode.ToStr() + "). Actualiza la página del servidor y usa el código nuevo."
        return
    end if
    parsed = ParseJson(response)
    if type(parsed) <> "roAssociativeArray" or safeString(parsed.token) = ""
        m.top.errorMessage = "La laptop respondió, pero no entregó una clave Roku válida."
        return
    end if
    m.top.token = parsed.token
end sub

function safeString(value as dynamic) as string
    if value = invalid then return ""
    return value.ToStr()
end function
