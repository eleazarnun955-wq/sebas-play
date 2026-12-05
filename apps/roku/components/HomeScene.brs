sub init()
    m.rows = m.top.FindNode("catalogRows")
    m.introOverlay = m.top.FindNode("brandIntroOverlay")
    m.introAudio = m.top.FindNode("brandIntroAudio")
    m.introTimer = m.top.FindNode("brandIntroTimer")
    ' Never let the decorative splash cover the functional Roku menu.
    ' The menu is available immediately and does not depend on a timer or audio callback.
    if m.introOverlay <> invalid then m.introOverlay.visible = false
    m.status = m.top.FindNode("status")
    m.actions = m.top.FindNode("topActions")
    m.rows.ObserveField("rowItemSelected", "onItemSelected")
    m.rows.ObserveField("rowItemFocused", "onItemFocused")
    m.actions.ObserveField("buttonSelected", "onActionSelected")
    m.focusedItem = invalid
    m.connectButton = m.actions.CreateChild("Button")
    m.connectButton.text = "Conectar laptop (IP y token)"
    m.refreshButton = m.actions.CreateChild("Button")
    m.refreshButton.text = "Actualizar biblioteca"
    m.catalogLoading = false
    m.directLaptopOnly = false
    m.dialogTransitionTimer = m.top.FindNode("laptopTokenDialogTimer")
    if m.dialogTransitionTimer <> invalid then m.dialogTransitionTimer.ObserveField("fire", "onLaptopTokenDialogTimer")
    m.registry = CreateObject("roRegistrySection", "SEBASPLAY308")
    ' Copy saved connection settings forward; never erase the older sections.
    previousRegistry = CreateObject("roRegistrySection", "SEBASPLAY307")
    legacyRegistry = CreateObject("roRegistrySection", "SEBASPLAY30")
    oldRegistry = CreateObject("roRegistrySection", "SEBASPLAY27")
    m.laptopUrl = m.registry.Read("laptopUrl")
    m.laptopToken = m.registry.Read("laptopToken")
    m.deviceToken = m.registry.Read("rokuDeviceToken")
    m.directLaptopOnly = (m.registry.Read("directLaptopOnly") = "true")
    if m.laptopUrl = invalid or m.laptopUrl = "" then m.laptopUrl = previousRegistry.Read("laptopUrl")
    if m.laptopToken = invalid or m.laptopToken = "" then m.laptopToken = previousRegistry.Read("laptopToken")
    if m.deviceToken = invalid or m.deviceToken = "" then m.deviceToken = previousRegistry.Read("rokuDeviceToken")
    if m.laptopUrl = invalid or m.laptopUrl = "" then m.laptopUrl = legacyRegistry.Read("laptopUrl")
    if m.laptopToken = invalid or m.laptopToken = "" then m.laptopToken = legacyRegistry.Read("laptopToken")
    if m.deviceToken = invalid or m.deviceToken = "" then m.deviceToken = legacyRegistry.Read("rokuDeviceToken")
    if m.laptopUrl = invalid or m.laptopUrl = "" then m.laptopUrl = oldRegistry.Read("laptopUrl")
    if m.laptopToken = invalid or m.laptopToken = "" then m.laptopToken = oldRegistry.Read("laptopToken")
    if m.deviceToken = invalid or m.deviceToken = "" then m.deviceToken = oldRegistry.Read("rokuDeviceToken")
    if m.deviceToken = invalid then m.deviceToken = ""
    m.syncedProgress = {}
    m.syncedFavorites = []
    if m.laptopUrl = invalid then m.laptopUrl = ""
    if m.laptopToken = invalid then m.laptopToken = ""
    if not m.directLaptopOnly and m.laptopUrl <> "" and m.laptopToken <> "" and m.deviceToken = "" then m.directLaptopOnly = true
    if m.laptopUrl <> "" then m.registry.Write("laptopUrl", m.laptopUrl)
    if m.laptopToken <> "" then m.registry.Write("laptopToken", m.laptopToken)
    if m.deviceToken <> "" then m.registry.Write("rokuDeviceToken", m.deviceToken)
    m.registry.Flush()
    ' Android launch arguments may arrive just after SceneGraph init; observe both fields.
    m.top.ObserveField("launchLaptopUrl", "onLaunchLaptopConnectionChanged")
    m.top.ObserveField("launchLaptopToken", "onLaunchLaptopConnectionChanged")
    m.top.ObserveField("launchMediaUrl", "onLaunchMediaChanged")
    m.top.ObserveField("launchMediaTitle", "onLaunchMediaChanged")
    if safeString(m.top.launchMediaUrl) <> "" then onLaunchMediaChanged()
    if safeString(m.top.launchLaptopUrl) <> "" and safeString(m.top.launchLaptopToken) <> ""
        onLaunchLaptopConnectionChanged()
    else if m.deviceToken <> ""
        syncRokuAccount()
    else
        loadCatalog()
    end if
    m.actions.SetFocus(true)
end sub


sub onLaunchLaptopConnectionChanged()
    launchUrl = safeString(m.top.launchLaptopUrl)
    launchToken = safeString(m.top.launchLaptopToken)
    if launchUrl = "" or launchToken = "" then return
    if launchUrl = m.laptopUrl and launchToken = m.laptopToken then return
    m.laptopUrl = launchUrl
    m.laptopToken = launchToken
    m.directLaptopOnly = false
    m.registry.Write("directLaptopOnly", "false")
    m.registry.Write("laptopUrl", m.laptopUrl)
    m.registry.Write("laptopToken", m.laptopToken)
    m.registry.Flush()
    m.status.text = "Android conectado. Cargando la biblioteca de tu laptop..."
    loadCatalog()
end sub

sub onLaunchMediaChanged()
    mediaUrl = safeString(m.top.launchMediaUrl)
    if mediaUrl = "" then return
    if Left(LCase(mediaUrl), 7) <> "http://" and Left(LCase(mediaUrl), 8) <> "https://"
        m.status.text = "La dirección del video enviada desde Android no es válida."
        return
    end if
    player = CreateObject("roSGNode", "PlayerScene")
    m.activePlayer = player
    player.videoUrl = mediaUrl
    player.videoTitle = safeString(m.top.launchMediaTitle)
    player.syncToken = ""
    player.contentType = ""
    player.contentId = ""
    m.top.AppendChild(player)
    player.ObserveField("wasClosed", "onPlayerClosed")
    player.ObserveField("errorMessage", "onPlayerError")
end sub


' Direct pairing: the Roku stores the laptop address and access token locally.
' This path does not require Android and does not modify the Windows server.
sub askLaptopAddress()
    dialog = CreateObject("roSGNode", "StandardKeyboardDialog")
    dialog.title = "Dirección de tu laptop"
    dialog.text = m.laptopUrl
    dialog.buttons = ["Siguiente", "Cancelar"]
    dialog.ObserveField("buttonSelected", "onLaptopAddressEntered")
    m.top.dialog = dialog
end sub

sub onLaptopAddressEntered()
    dialog = m.top.dialog
    if dialog = invalid or dialog.buttonSelected <> 0
        m.top.dialog = invalid
        return
    end if
    value = Trim(dialog.text)
    m.top.dialog = invalid
    if Left(LCase(value), 7) <> "http://" and Left(LCase(value), 8) <> "https://"
        value = "http://" + value
    end if
    if Right(value, 1) = "/" then value = Left(value, Len(value) - 1)
    if InStr(1, value, ":8787") = 0 then value = value + ":8787"
    if InStr(1, value, " ") > 0 or InStr(1, value, "127.0.0.1") > 0 or InStr(1, value, "localhost") > 0
        m.status.text = "Dirección no válida. Usa la IP de tu laptop, por ejemplo http://192.168.1.5:8787."
        m.actions.SetFocus(true)
        return
    end if
    m.pendingLaptopUrl = value
    m.status.text = "Dirección lista. Introduce ahora el token privado de la laptop."
    if m.dialogTransitionTimer <> invalid
        m.dialogTransitionTimer.control = "start"
    else
        askLaptopToken()
    end if
end sub

sub onLaptopTokenDialogTimer()
    if m.pendingLaptopUrl <> "" then askLaptopToken()
end sub

sub askLaptopToken()
    dialog = CreateObject("roSGNode", "StandardKeyboardDialog")
    dialog.title = "Token privado de la laptop"
    dialog.text = ""
    dialog.buttons = ["Conectar", "Cancelar"]
    dialog.ObserveField("buttonSelected", "onLaptopTokenEntered")
    m.top.dialog = dialog
end sub

sub onLaptopTokenEntered()
    dialog = m.top.dialog
    if dialog = invalid or dialog.buttonSelected <> 0
        m.top.dialog = invalid
        m.actions.SetFocus(true)
        return
    end if
    token = Trim(dialog.text)
    m.top.dialog = invalid
    ' Restore remote focus immediately after dismissing the token dialog.
    ' Without this, Roku can appear frozen while the catalog Task is running.
    if m.actions <> invalid then m.actions.SetFocus(true)
    if Len(token) < 24
        m.status.text = "El token parece incompleto. Revisa el archivo SEBAS-PLAY-ACCESS-TOKEN.txt de la laptop."
        m.actions.SetFocus(true)
        return
    end if
    m.laptopUrl = m.pendingLaptopUrl
    m.laptopToken = token
    m.directLaptopOnly = true
    m.registry.Write("laptopUrl", m.laptopUrl)
    m.registry.Write("laptopToken", m.laptopToken)
    m.registry.Write("directLaptopOnly", "true")
    m.registry.Flush()
    m.status.text = "Conectando Roku directamente con tu laptop..."
    if m.actions <> invalid then m.actions.SetFocus(true)
    loadCatalog()
end sub

sub onActionSelected()
    index = m.actions.buttonSelected
    if index = 0
        askLaptopAddress()
    else if index = 1
        loadCatalog()
    end if
end sub

sub loadCatalog()
    ' Never start overlapping catalog scans. Roku remains navigable while one scan runs.
    if m.catalogLoading
        m.status.text = "La biblioteca ya se está actualizando. Espera a que termine; el menú sigue disponible."
        return
    end if
    m.catalogLoading = true
    if m.refreshButton <> invalid then m.refreshButton.enabled = false
    m.status.text = "Actualizando biblioteca en segundo plano..."
    m.task = CreateObject("roSGNode", "CatalogTask")
    m.task.laptopUrl = m.laptopUrl
    m.task.laptopToken = m.laptopToken
    m.task.localOnly = m.directLaptopOnly
    m.task.ObserveField("catalog", "onCatalogLoaded")
    m.task.ObserveField("errorMessage", "onCatalogError")
    m.task.ObserveField("finished", "onCatalogFinished")
    m.task.ObserveField("state", "onCatalogTaskState")
    ' SceneGraph Task nodes must be attached to the scene before RUN.
    m.top.AppendChild(m.task)
    m.task.control = "RUN"
end sub

sub onCatalogFinished()
    m.catalogLoading = false
    if m.refreshButton <> invalid then m.refreshButton.enabled = true
    if m.rows <> invalid and m.rows.content <> invalid and m.rows.content.GetChildCount() > 0
        m.rows.SetFocus(true)
    else if m.actions <> invalid
        m.actions.SetFocus(true)
    end if
    if m.task <> invalid
        finalMessage = safeString(m.task.errorMessage)
        if finalMessage <> ""
            m.status.text = finalMessage
        else
            m.status.text = "Biblioteca actualizada. Puedes seguir navegando."
        end if
        m.top.RemoveChild(m.task)
        m.task = invalid
    end if
end sub

sub onCatalogTaskState()
    if m.task = invalid then return
    taskState = LCase(safeString(m.task.state))
    ' Roku Task state values are lowercase. Recover the UI if a task is stopped unexpectedly.
    if taskState = "stop" and not m.task.finished
        m.catalogLoading = false
        if m.refreshButton <> invalid then m.refreshButton.enabled = true
        m.status.text = "La conexión se detuvo. La pantalla sigue disponible; vuelve a intentarlo."
        m.top.RemoveChild(m.task)
        m.task = invalid
    end if
end sub

sub onCatalogLoaded()
    catalog = m.task.catalog
    if catalog <> invalid
        appendSyncedFavorites(catalog)
        m.rows.content = catalog
        ' Once the first rows arrive, place focus on the catalog so the remote
        ' can move through titles immediately, even while secondary requests run.
        if catalog.GetChildCount() > 0 then m.rows.SetFocus(true)
    end if
    if m.task.errorMessage <> invalid and m.task.errorMessage <> "" then m.status.text = m.task.errorMessage
end sub

sub onCatalogError()
    if m.task.errorMessage <> invalid and m.task.errorMessage <> ""
        m.status.text = m.task.errorMessage
    else
        m.status.text = "Explora con tu control remoto"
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
    m.focusedItem = item
    mediaUrl = item.Url
    if mediaUrl = invalid or mediaUrl = ""
        m.status.text = "Este título todavía no tiene un video autorizado disponible."
        return
    end if
    if LCase(Left(mediaUrl, 8)) <> "https://" and LCase(Left(mediaUrl, 7)) <> "http://"
        m.status.text = "La dirección del video no es válida."
        return
    end if
    player = CreateObject("roSGNode", "PlayerScene")
    m.activePlayer = player
    player.videoUrl = mediaUrl
    player.videoTitle = item.Title
    player.syncToken = m.deviceToken
    player.contentType = safeString(item.contentType)
    player.contentId = safeString(item.contentId)
    if Len(player.contentId) <> 36 then player.contentId = ""
    progressKey = player.contentType + "_" + player.contentId
    if m.syncedProgress.DoesExist(progressKey) then player.resumeSeconds = m.syncedProgress[progressKey]
    m.top.AppendChild(player)
    player.ObserveField("wasClosed", "onPlayerClosed")
    player.ObserveField("errorMessage", "onPlayerError")
end sub

sub onPlayerClosed()
    m.rows.SetFocus(true)
end sub

sub onPlayerError()
    if m.activePlayer <> invalid and m.activePlayer.errorMessage <> invalid and m.activePlayer.errorMessage <> ""
        m.status.text = m.activePlayer.errorMessage
    end if
end sub

sub onItemFocused()
    selection = m.rows.rowItemFocused
    if selection = invalid then return
    rowIndex = selection[0]
    itemIndex = selection[1]
    if m.rows.content = invalid then return
    row = m.rows.content.GetChild(rowIndex)
    if row = invalid then return
    m.focusedItem = row.GetChild(itemIndex)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "options"
        toggleFocusedFavorite()
        return true
    end if
    return false
end function

sub toggleFocusedFavorite()
    if m.deviceToken = "" or m.focusedItem = invalid
        m.status.text = "Vincula Roku con Android y selecciona una película o episodio para guardar favoritos."
        return
    end if
    item = m.focusedItem
    contentType = safeString(item.contentType)
    contentId = safeString(item.contentId)
    if (contentType <> "movie" and contentType <> "series" and contentType <> "channel") or Len(contentId) <> 36
        m.status.text = "Este elemento no admite favoritos sincronizados."
        return
    end if
    operation = "add"
    for each favorite in m.syncedFavorites
        if safeString(favorite.content_type) = contentType and safeString(favorite.content_id) = contentId
            operation = "remove"
            exit for
        end if
    end for
    startSyncTask("favorite", { content_type: contentType, content_id: contentId, operation: operation })
end sub

sub askRokuPairCode()
    dialog = CreateObject("roSGNode", "StandardKeyboardDialog")
    dialog.title = "Código de SEBAS PLAY en Android"
    dialog.text = ""
    dialog.buttons = ["Vincular", "Cancelar"]
    dialog.ObserveField("buttonSelected", "onRokuPairCodeEntered")
    m.top.dialog = dialog
end sub

sub onRokuPairCodeEntered()
    dialog = m.top.dialog
    if dialog = invalid or dialog.buttonSelected <> 0
        m.top.dialog = invalid
        return
    end if
    code = UCase(Trim(dialog.text))
    m.top.dialog = invalid
    if Len(code) <> 12
        m.status.text = "El código debe tener 12 caracteres. Genera uno nuevo en Android."
        return
    end if
    m.status.text = "Vinculando Roku con tu cuenta SEBAS PLAY..."
    startSyncTask("pair-device", { code: code, device_name: "SEBAS PLAY Roku" })
end sub

sub syncRokuAccount()
    if m.deviceToken = ""
        m.status.text = "Primero vincula este Roku desde tu cuenta Android."
        return
    end if
    startSyncTask("sync", {})
end sub

sub startSyncTask(action as string, payload as object)
    if m.syncTask <> invalid and m.syncTask.control = "RUN"
        m.status.text = "Hay una sincronización en curso. Espera un momento..."
        return
    end if
    m.syncTask = CreateObject("roSGNode", "SyncTask")
    m.syncTask.action = action
    m.syncTask.deviceToken = m.deviceToken
    m.syncTask.payload = payload
    m.syncTask.ObserveField("response", "onSyncTaskCompleted")
    m.syncTask.ObserveField("errorMessage", "onSyncTaskError")
    ' Keep account synchronization on an attached SceneGraph Task node.
    m.top.AppendChild(m.syncTask)
    m.syncTask.control = "RUN"
end sub

sub onSyncTaskError()
    if m.syncTask <> invalid and m.syncTask.errorMessage <> ""
        m.status.text = m.syncTask.errorMessage
        if m.syncTask.action = "sync" then loadCatalog()
    end if
end sub

sub onSyncTaskCompleted()
    if m.syncTask = invalid then return
    response = m.syncTask.response
    if response = invalid or response = ""
        m.status.text = "El servicio de sincronización no devolvió datos."
        return
    end if
    parsed = ParseJson(response)
    if type(parsed) <> "roAssociativeArray"
        m.status.text = "La respuesta de sincronización no es válida."
        return
    end if
    if m.syncTask.action = "pair-device"
        if safeString(parsed.device_token) = ""
            m.status.text = "La vinculación no devolvió un token válido."
            return
        end if
        m.deviceToken = parsed.device_token
        m.registry.Write("rokuDeviceToken", m.deviceToken)
        m.registry.Flush()
        syncRokuAccount()
        return
    else if m.syncTask.action = "favorite"
        m.status.text = "Favorito actualizado. Sincronizando tu lista..."
        syncRokuAccount()
        return
    end if
    m.syncedProgress = {}
    m.syncedFavorites = []
    if type(parsed.favorites) = "roArray" then m.syncedFavorites = parsed.favorites
    if type(parsed.watch_progress) = "roArray"
        for each entry in parsed.watch_progress
            key = safeString(entry.content_type) + "_" + safeString(entry.content_id)
            m.syncedProgress[key] = Val(safeString(entry.position_seconds))
        end for
    end if
    favoritesCount = 0
    if type(parsed.favorites) = "roArray" then favoritesCount = parsed.favorites.Count()
    m.status.text = "Roku vinculado. Sincronizados " + favoritesCount.ToStr() + " favoritos y " + m.syncedProgress.Count().ToStr() + " avances de reproducción."
    loadCatalog()
end sub

function safeString(value as dynamic) as string
    if value = invalid then return ""
    return value.ToStr()
end function

sub appendSyncedFavorites(root as object)
    if type(m.syncedFavorites) <> "roArray" or m.syncedFavorites.Count() = 0 then return
    favoritesRow = CreateObject("roSGNode", "ContentNode")
    favoritesRow.Title = "Mi lista sincronizada"
    for each favorite in m.syncedFavorites
        favoriteType = safeString(favorite.content_type)
        favoriteId = safeString(favorite.content_id)
        for rowIndex = 0 to root.GetChildCount() - 1
            sourceRow = root.GetChild(rowIndex)
            if sourceRow <> invalid
                for itemIndex = 0 to sourceRow.GetChildCount() - 1
                    sourceItem = sourceRow.GetChild(itemIndex)
                    if sourceItem <> invalid and safeString(sourceItem.contentType) = favoriteType and safeString(sourceItem.contentId) = favoriteId
                        copy = favoritesRow.CreateChild("ContentNode")
                        copy.Title = sourceItem.Title
                        copy.Description = sourceItem.Description
                        copy.Url = sourceItem.Url
                        copy.StreamFormat = sourceItem.StreamFormat
                        copy.HDPosterUrl = sourceItem.HDPosterUrl
                        copy.AddFields({ contentType: favoriteType, contentId: favoriteId })
                        exit for
                    end if
                end for
            end if
        end for
    end for
    if favoritesRow.GetChildCount() > 0 then root.AppendChild(favoritesRow)
end sub
