sub init()
    m.rows = m.top.FindNode("catalogRows")
    m.status = m.top.FindNode("status")
    m.connectButton = m.top.FindNode("connectButton")
    m.addressButton = m.top.FindNode("addressButton")

    m.connectButton.ObserveField("buttonSelected", "onConnectSelected")
    m.addressButton.ObserveField("buttonSelected", "onAddressSelected")
    m.rows.ObserveField("rowItemSelected", "onItemSelected")

    m.settings = CreateObject("roRegistrySection", "SEBASPLAY")
    m.serverUrl = m.settings.Read("serverUrl", SebasPlayDefaultServerUrl())
    m.accessToken = m.settings.Read("accessToken", "")

    if m.accessToken = ""
        m.status.text = "Conecta Roku con tu laptop. Pulsa Conectar / configurar para introducir el token privado."
    else
        startCatalog()
    end if
    m.connectButton.SetFocus(true)
end sub

sub onConnectSelected()
    if m.accessToken = ""
        showTokenDialog()
    else
        startCatalog()
    end if
end sub

sub onAddressSelected()
    dialog = CreateObject("roSGNode", "KeyboardDialog")
    dialog.title = "Dirección de tu laptop"
    dialog.message = "Escribe la dirección local del servidor, por ejemplo http://192.168.1.5:8787"
    dialog.buttons = ["Guardar", "Cancelar"]
    dialog.text = m.serverUrl
    dialog.ObserveField("buttonSelected", "onAddressDialogButton")
    m.activeDialog = dialog
    m.top.dialog = dialog
end sub

sub onAddressDialogButton()
    if m.activeDialog.buttonSelected = 0
        value = Trim(m.activeDialog.text)
        if value <> "" and (LCase(Left(value, 7)) = "http://" or LCase(Left(value, 8)) = "https://")
            m.serverUrl = value
            m.settings.Write("serverUrl", m.serverUrl)
            m.settings.Flush()
            m.status.text = "Dirección guardada: " + m.serverUrl
        else
            m.status.text = "Dirección no válida. Debe comenzar con http:// o https://."
        end if
    end if
    m.activeDialog.close = true
    m.top.dialog = invalid
end sub

sub showTokenDialog()
    dialog = CreateObject("roSGNode", "KeyboardDialog")
    dialog.title = "Token privado de tu laptop"
    dialog.message = "Introduce el token del archivo SEBAS-PLAY-ACCESS-TOKEN.txt. No lo compartas."
    dialog.buttons = ["Guardar y conectar", "Cancelar"]
    dialog.text = ""
    dialog.keyboard.textEditBox.secureMode = true
    dialog.ObserveField("buttonSelected", "onTokenDialogButton")
    m.activeDialog = dialog
    m.top.dialog = dialog
end sub

sub onTokenDialogButton()
    if m.activeDialog.buttonSelected = 0
        value = Trim(m.activeDialog.text)
        if Len(value) >= 24
            m.accessToken = value
            m.settings.Write("accessToken", m.accessToken)
            m.settings.Flush()
            m.activeDialog.close = true
            m.top.dialog = invalid
            startCatalog()
            return
        else
            m.status.text = "El token parece incompleto. Introdúcelo completo e inténtalo de nuevo."
        end if
    end if
    m.activeDialog.close = true
    m.top.dialog = invalid
end sub

sub startCatalog()
    m.status.text = "Conectando directamente con " + m.serverUrl + " ..."
    m.rows.content = CreateObject("roSGNode", "ContentNode")
    m.task = CreateObject("roSGNode", "CatalogTask")
    m.task.serverUrl = m.serverUrl
    m.task.accessToken = m.accessToken
    m.task.ObserveField("catalog", "onCatalogLoaded")
    m.task.ObserveField("errorMessage", "onCatalogError")
    m.top.AppendChild(m.task)
    m.task.control = "RUN"
end sub

sub onCatalogLoaded()
    catalog = m.task.catalog
    if catalog <> invalid
        m.rows.content = catalog
        if catalog.GetChildCount() = 0
            if m.task.errorMessage <> invalid and m.task.errorMessage <> ""
                m.status.text = m.task.errorMessage
            else
                m.status.text = "No hay videos disponibles en la laptop."
            end if
        else
            m.status.text = "Conexión directa lista · " + m.serverUrl
        end if
    else
        m.status.text = "No se pudo leer el catálogo de tu laptop."
    end if
end sub

sub onCatalogError()
    if m.task.errorMessage <> invalid and m.task.errorMessage <> ""
        m.status.text = m.task.errorMessage
    else
        m.status.text = "No se pudo conectar con el servidor de tu laptop."
    end if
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
        m.status.text = "Este título no tiene una dirección de video disponible."
        return
    end if
    if LCase(Left(mediaUrl, 8)) <> "https://" and LCase(Left(mediaUrl, 7)) <> "http://"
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
