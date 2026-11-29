sub init()
    m.rows = m.top.FindNode("catalogRows")
    m.status = m.top.FindNode("status")
    m.rows.ObserveField("rowItemSelected", "onItemSelected")
    m.rows.SetFocus(true)

    ' El catálogo compartido abre primero. La biblioteca de la laptop es opcional.
    startCatalogLoad()
end sub

sub startCatalogLoad()
    m.status.text = "Conectando con el catálogo de SEBAS PLAY..."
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

    ' Compatibilidad hacia atrás: si Android inicia Roku con los datos de la laptop,
    ' se agrega la biblioteca local sin bloquear el catálogo público.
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
        for each extraRow in extra.GetChildren(-1, 0)
            copiedRow = current.CreateChild("ContentNode")
            copiedRow.Title = extraRow.Title
            for each extraItem in extraRow.GetChildren(-1, 0)
                copiedItem = copiedRow.CreateChild("ContentNode")
                copiedItem.Title = extraItem.Title
                copiedItem.Description = extraItem.Description
                copiedItem.Url = extraItem.Url
                copiedItem.StreamFormat = extraItem.StreamFormat
                if extraItem.HDPosterUrl <> invalid then copiedItem.HDPosterUrl = extraItem.HDPosterUrl
                if extraItem.contentType <> invalid and extraItem.contentId <> invalid
                    copiedItem.AddFields({ contentType: extraItem.contentType, contentId: extraItem.contentId })
                end if
            end for
        end for
        m.rows.content = current
        m.status.text = "Catálogo SEBAS PLAY y biblioteca de tu laptop conectados."
    end if
end sub

sub onLaptopCatalogError()
    ' Un fallo de la laptop no debe impedir usar el catálogo público.
    m.status.text = "Catálogo SEBAS PLAY listo. No se pudo añadir la biblioteca de la laptop."
end sub

sub onCatalogError()
    message = m.task.errorMessage
    if message = invalid or message = "" then message = "No se pudo conectar con el catálogo."
    m.status.text = message
    m.rows.SetFocus(true)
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