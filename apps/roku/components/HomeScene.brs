sub init()
    m.rows = m.top.FindNode("catalogRows")
    m.status = m.top.FindNode("status")
    m.serverInput = m.top.FindNode("serverInput")
    m.tokenInput = m.top.FindNode("tokenInput")
    m.serverLabel = m.top.FindNode("serverLabel")
    m.tokenLabel = m.top.FindNode("tokenLabel")
    m.connectButton = m.top.FindNode("connectButton")

    m.rows.ObserveField("rowItemSelected", "onItemSelected")
    m.connectButton.ObserveField("buttonSelected", "onConnectPressed")

    if m.top.serverUrl <> invalid and m.top.serverUrl <> "" then m.serverInput.text = m.top.serverUrl
    if m.top.accessToken <> invalid and m.top.accessToken <> "" then m.tokenInput.text = m.top.accessToken

    if m.serverInput.text <> "" and m.tokenInput.text <> ""
        startCatalogLoad()
    else
        showConnectionForm("Conecta tu laptop para cargar tu biblioteca.")
        m.serverInput.SetFocus(true)
    end if
end sub

sub showConnectionForm(message as string)
    m.status.text = message
    m.serverLabel.visible = true
    m.serverInput.visible = true
    m.tokenLabel.visible = true
    m.tokenInput.visible = true
    m.connectButton.visible = true
    m.rows.visible = false
end sub

sub hideConnectionForm()
    m.serverLabel.visible = false
    m.serverInput.visible = false
    m.tokenLabel.visible = false
    m.tokenInput.visible = false
    m.connectButton.visible = false
    m.rows.visible = true
end sub

sub onConnectPressed()
    server = m.serverInput.text
    token = m.tokenInput.text
    if server = invalid or server.Trim() = "" or token = invalid or token.Trim() = ""
        showConnectionForm("Escribe la dirección y el token de tu laptop.")
        return
    end if
    m.top.serverUrl = server.Trim()
    m.top.accessToken = token.Trim()
    startCatalogLoad()
end sub

sub startCatalogLoad()
    hideConnectionForm()
    m.status.text = "Conectando con la biblioteca de tu laptop..."
    m.rows.visible = false

    if m.task <> invalid then m.top.RemoveChild(m.task)
    m.task = CreateObject("roSGNode", "CatalogTask")
    m.task.serverUrl = m.top.serverUrl
    m.task.accessToken = m.top.accessToken
    m.task.ObserveField("catalog", "onCatalogLoaded")
    m.task.ObserveField("errorMessage", "onCatalogError")
    m.top.AppendChild(m.task)
    m.task.control = "RUN"
end sub

sub onCatalogLoaded()
    catalog = m.task.catalog
    if catalog = invalid
        showConnectionForm("No se pudo leer la biblioteca. Revisa la dirección y el token.")
        return
    end if

    m.rows.content = catalog
    m.rows.visible = true
    if catalog.GetChildCount() = 0
        showConnectionForm("La conexión respondió, pero no hay videos compatibles.")
    else
        m.status.text = m.task.errorMessage
        m.rows.SetFocus(true)
    end if
end sub

sub onCatalogError()
    message = m.task.errorMessage
    if message = invalid or message = "" then message = "No se pudo conectar con la laptop."
    showConnectionForm(message)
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
        m.status.text = "Este título no tiene un video disponible."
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
