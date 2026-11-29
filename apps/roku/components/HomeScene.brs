sub init()
    m.rows = m.top.FindNode("catalogRows")
    m.status = m.top.FindNode("status")
    m.serverInput = m.top.FindNode("serverInput")
    m.tokenInput = m.top.FindNode("tokenInput")
    m.serverLabel = m.top.FindNode("serverLabel")
    m.tokenLabel = m.top.FindNode("tokenLabel")
    m.connectButton = m.top.FindNode("connectButton")
    m.focusTarget = "server"

    m.rows.ObserveField("rowItemSelected", "onItemSelected")
    m.connectButton.ObserveField("buttonSelected", "onConnectPressed")

    if m.top.serverUrl <> invalid and m.top.serverUrl <> "" then m.serverInput.text = m.top.serverUrl
    if m.top.accessToken <> invalid and m.top.accessToken <> "" then m.tokenInput.text = m.top.accessToken

    m.top.SetFocus(true)
    if m.serverInput.text <> "" and m.tokenInput.text <> ""
        startCatalogLoad()
    else
        showConnectionForm("Conecta tu laptop para cargar tu biblioteca.")
        focusConnectionControl("server")
    end if
end sub

' Mantiene una ruta de foco explícita para el control remoto Roku.
sub focusConnectionControl(target as string)
    m.focusTarget = target
    if target = "server"
        m.serverInput.SetFocus(true)
    else if target = "token"
        m.tokenInput.SetFocus(true)
    else if target = "connect"
        m.connectButton.SetFocus(true)
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press or not m.connectionFormVisible then return false

    if key = "down"
        if m.focusTarget = "server"
            focusConnectionControl("token")
            return true
        else if m.focusTarget = "token"
            focusConnectionControl("connect")
            return true
        end if
    else if key = "up"
        if m.focusTarget = "connect"
            focusConnectionControl("token")
            return true
        else if m.focusTarget = "token"
            focusConnectionControl("server")
            return true
        end if
    end if

    return false
end function

sub showConnectionForm(message as string)
    m.connectionFormVisible = true
    m.status.text = message
    m.serverLabel.visible = true
    m.serverInput.visible = true
    m.tokenLabel.visible = true
    m.tokenInput.visible = true
    m.connectButton.visible = true
    m.rows.visible = false
    focusConnectionControl("server")
end sub

sub hideConnectionForm()
    m.connectionFormVisible = false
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

    server = server.Trim()
    if not server.StartsWith("http://") and not server.StartsWith("https://")
        server = "http://" + server
    end if

    m.top.serverUrl = server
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
        message = m.task.errorMessage
        if message = invalid then message = "Biblioteca conectada."
        m.status.text = message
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
    if mediaUrl = invalid or mediaUrl = ""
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
