sub init()
    m.rows = m.top.FindNode("catalogRows")
    m.status = m.top.FindNode("status")
    m.retryButton = m.top.FindNode("retryButton")
    m.rows.ObserveField("rowItemSelected", "onItemSelected")
    m.retryButton.ObserveField("buttonSelected", "onRetrySelected")

    m.task = CreateObject("roSGNode", "CatalogTask")
    m.task.ObserveField("catalog", "onCatalogLoaded")
    m.task.ObserveField("errorMessage", "onCatalogError")
    m.task.ObserveField("progressMessage", "onCatalogProgress")
    m.top.AppendChild(m.task)
    startCatalogLoad()
end sub

sub startCatalogLoad()
    m.retryButton.visible = false
    m.status.text = "Iniciando conexión..."
    if m.task.state = "RUN" then return
    m.task.catalog = invalid
    m.task.errorMessage = ""
    m.task.control = "RUN"
end sub

sub onRetrySelected()
    startCatalogLoad()
end sub

sub onCatalogProgress()
    message = m.task.progressMessage
    if message <> invalid and message <> "" then m.status.text = message
end sub

sub onCatalogLoaded()
    if m.task = invalid or m.task.catalog = invalid
        onCatalogError()
        return
    end if

    m.rows.content = m.task.catalog
    m.rows.visible = true
    if m.task.catalog.GetChildCount() = 0
        m.status.text = "No hay títulos publicados o no se pudo completar la conexión."
        m.retryButton.visible = true
        m.retryButton.SetFocus(true)
    else
        m.status.text = "Catálogo listo. Explora con tu control remoto."
        m.retryButton.visible = false
        m.rows.SetFocus(true)
    end if

    ' La biblioteca local se carga aparte: si falla, no bloquea el catálogo público.
    if m.top.serverUrl <> invalid and m.top.serverUrl <> "" and m.top.accessToken <> invalid and m.top.accessToken <> ""
        startLaptopCatalogLoad()
    end if
end sub

sub startLaptopCatalogLoad()
    m.status.text = "Catálogo listo. Añadiendo la biblioteca de tu laptop..."
    m.laptopTask = CreateObject("roSGNode", "LaptopCatalogTask")
    m.laptopTask.serverUrl = m.top.serverUrl
    m.laptopTask.accessToken = m.top.accessToken
    m.laptopTask.ObserveField("catalog", "onLaptopCatalogLoaded")
    m.laptopTask.ObserveField("errorMessage", "onLaptopCatalogError")
    m.top.AppendChild(m.laptopTask)
    m.laptopTask.control = "RUN"
end sub

sub onLaptopCatalogLoaded()
    extra = m.laptopTask.catalog
    if extra <> invalid and extra.GetChildCount() > 0
        current = m.rows.content
        for rowIndex = 0 to extra.GetChildCount() - 1
            extraRow = extra.GetChild(rowIndex)
            copiedRow = current.CreateChild("ContentNode")
            copiedRow.Title = extraRow.Title
            for itemIndex = 0 to extraRow.GetChildCount() - 1
                extraItem = extraRow.GetChild(itemIndex)
                copiedItem = copiedRow.CreateChild("ContentNode")
                copiedItem.Title = extraItem.Title
                copiedItem.Description = extraItem.Description
                copiedItem.Url = extraItem.Url
                copiedItem.StreamFormat = extraItem.StreamFormat
                if extraItem.HDPosterUrl <> invalid then copiedItem.HDPosterUrl = extraItem.HDPosterUrl
                copiedItem.AddFields({ contentType: "movie", contentId: extraItem.contentId })
            end for
        end for
        m.rows.content = current
        m.status.text = "Catálogo SEBAS PLAY y biblioteca de tu laptop conectados."
    end if
end sub

sub onLaptopCatalogError()
    m.status.text = "Catálogo SEBAS PLAY listo. No se pudo añadir la biblioteca de la laptop."
end sub

sub onCatalogError()
    message = m.task.errorMessage
    if message = invalid or message = "" then message = "No se pudo conectar. Comprueba Internet e inténtalo de nuevo."
    m.status.text = message
    m.retryButton.visible = true
    m.retryButton.SetFocus(true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    return false
end function

sub onItemSelected()
    selection = m.rows.rowItemSelected
    if selection = invalid then return
    rowIndex = selection[0]
    itemIndex = selection[1]
    row = m.rows.content.GetChild(rowIndex)
    if row = invalid then return
    item = row.GetChild(itemIndex)
    if item = invalid then return

    mediaUrl = item.Url
    if mediaUrl = invalid or mediaUrl = ""
        m.status.text = "Este título todavía no tiene una transmisión disponible."
        return
    end if

    player = CreateObject("roSGNode", "PlayerScene")
    player.videoUrl = mediaUrl
    player.videoTitle = item.Title
    m.top.AppendChild(player)
    player.ObserveField("wasClosed", "onPlayerClosed")
end sub

sub onPlayerClosed()
    m.rows.SetFocus(true)
end sub
