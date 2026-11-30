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
    m.status.text = "Conectando con SEBAS PLAY..."
    m.task.catalog = invalid
    m.task.errorMessage = ""
    if m.task.state = "RUN" then return
    m.task.control = "RUN"
end sub

sub onCatalogProgress()
    message = m.task.progressMessage
    if message <> invalid and message <> "" then m.status.text = message
end sub

sub onCatalogLoaded()
    catalog = m.task.catalog
    if catalog <> invalid
        m.rows.content = catalog
        if catalog.GetChildCount() = 0
            m.status.text = "No hay títulos publicados. Puedes volver a intentarlo."
            m.retryButton.visible = true
            m.retryButton.SetFocus(true)
        else
            m.status.text = "Catálogo conectado. Explora con tu control remoto."
            m.retryButton.visible = false
            m.rows.SetFocus(true)
        end if
    else
        onCatalogError()
    end if
end sub

sub onCatalogError()
    message = m.task.errorMessage
    if message <> invalid and message <> "" then
        m.status.text = message
    else
        m.status.text = "No se pudo conectar. Revisa Internet e inténtalo de nuevo."
    end if
    m.retryButton.visible = true
    m.retryButton.SetFocus(true)
end sub

sub onRetrySelected()
    startCatalogLoad()
end sub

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
    if mediaUrl = invalid or mediaUrl = "" then
        m.status.text = "Este título todavía no tiene un video autorizado disponible."
        return
    end if
    if LCase(Left(mediaUrl, 8)) <> "https://" and LCase(Left(mediaUrl, 7)) <> "http://" then
        m.status.text = "La dirección del video no es válida."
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
