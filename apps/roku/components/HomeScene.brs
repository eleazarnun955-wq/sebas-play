sub init()
    m.rows = m.top.FindNode("catalogRows")
    m.status = m.top.FindNode("status")
    m.rows.ObserveField("rowItemSelected", "onItemSelected")

    ' El catálogo es la pantalla inicial. La laptop es una fuente opcional,
    ' nunca un requisito para abrir SEBAS PLAY.
    m.rows.SetFocus(true)
    startCatalogLoad()
end sub

sub startCatalogLoad()
    m.status.text = "Conectando con el catálogo de SEBAS PLAY..."
    if m.task <> invalid then m.top.RemoveChild(m.task)
    m.task = CreateObject("roSGNode", "CatalogTask")
    m.task.ObserveField("catalog", "onCatalogLoaded")
    m.task.ObserveField("errorMessage", "onCatalogError")
    m.top.AppendChild(m.task)
    m.task.control = "RUN"
end sub

sub onCatalogLoaded()
    if m.task = invalid or m.task.catalog = invalid
        m.status.text = "No se pudo cargar el catálogo. Comprueba tu conexión a Internet."
        return
    end if

    m.rows.content = m.task.catalog
    m.rows.visible = true
    m.rows.SetFocus(true)
    if m.task.catalog.GetChildCount() = 0
        m.status.text = "Catálogo conectado. Todavía no hay títulos publicados."
    else
        m.status.text = "Explora películas y canales con las flechas del control remoto."
    end if
end sub

sub onCatalogError()
    message = m.task.errorMessage
    if message = invalid or message = "" then message = "No se pudo conectar con el catálogo."
    m.status.text = message
    m.rows.SetFocus(true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "OK" then return false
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