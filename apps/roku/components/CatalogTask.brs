sub init()
    m.top.functionName = "loadCatalog"
end sub

sub loadCatalog()
    root = CreateObject("roSGNode", "ContentNode")
    root.title = "SEBAS PLAY"
    url = SebasPlaySupabaseUrl()
    key = SebasPlayPublishableKey()

    if key = "" or key = "REPLACE_WITH_SUPABASE_PUBLISHABLE_KEY"
        m.top.errorMessage = "Falta configurar la clave pública de Supabase en apps/roku/source/config.brs."
        m.top.catalog = root
        return
    end if

    ' Todas las solicitudes ocurren en este Task, nunca en el hilo visual.
    ' Cada transferencia tiene límite de conexión y velocidad mínima para
    ' impedir que una respuesta detenida deje el catálogo esperando sin fin.
    moviesOk = loadCollection(root, url, key, "movies", "Películas", "id,title,synopsis,poster_url,release_year,age_rating,video_url", "title")
    seriesOk = loadCollection(root, url, key, "series", "Series", "id,title,synopsis,poster_url,release_year,age_rating", "title")
    liveOk = loadCollection(root, url, key, "live_channels", "TV en vivo", "id,name,logo_url,category,country_code,stream_url", "name")

    if not moviesOk and not seriesOk and not liveOk
        if m.top.errorMessage = invalid or m.top.errorMessage = ""
            m.top.errorMessage = "No se pudo consultar el catálogo. Revisa internet y la configuración de Supabase."
        end if
    end if
    m.top.catalog = root
end sub

function loadCollection(root as object, baseUrl as string, key as string, tableName as string, sectionTitle as string, fields as string, sortField as string) as boolean
    request = CreateObject("roUrlTransfer")
    request.SetCertificatesFile("common:/certs/ca-bundle.crt")
    request.InitClientCertificates()

    ' 6 s para establecer conexión. Si la transferencia queda prácticamente
    ' detenida, Roku la cancela tras el periodo de velocidad mínima.
    request.SetConnectionTimeout(6)
    request.SetMinimumTransferRate(1, 8)
    request.SetUrl(baseUrl + "/rest/v1/" + tableName + "?select=" + fields + "&is_published=eq.true&order=created_at.desc&limit=40")
    request.AddHeader("apikey", key)
    request.AddHeader("Authorization", "Bearer " + SebasPlayAnonJwt())
    request.AddHeader("Accept", "application/json")

    response = request.GetToString()
    statusCode = request.GetResponseCode()

    if response = invalid or response = ""
        reason = request.GetFailureReason()
        if reason = invalid or reason = "" then reason = "tiempo de espera agotado o sin respuesta"
        m.top.errorMessage = "No se pudo cargar " + sectionTitle + ": " + reason + "."
        return false
    end if

    if statusCode < 200 or statusCode >= 300
        m.top.errorMessage = "Supabase respondió HTTP " + statusCode.ToStr() + " al cargar " + sectionTitle + "."
        return false
    end if

    parsed = ParseJson(response)
    if type(parsed) <> "roArray"
        m.top.errorMessage = "La respuesta del catálogo " + sectionTitle + " no es válida."
        return false
    end if

    section = CreateObject("roSGNode", "ContentNode")
    section.Title = sectionTitle
    for each entry in parsed
        item = section.CreateChild("ContentNode")
        if tableName = "live_channels"
            item.Title = safeString(entry.name)
            item.Description = safeString(entry.category)
            item.Url = safeString(entry.stream_url)
            item.HDPosterUrl = safeString(entry.logo_url)
            item.AddFields({ contentType: "channel", contentId: safeString(entry.id) })
        else
            item.Title = safeString(entry.title)
            item.Description = safeString(entry.synopsis)
            item.HDPosterUrl = safeString(entry.poster_url)
            item.AddFields({ contentType: tableName, contentId: safeString(entry.id) })
            item.AddFields({ year: safeString(entry.release_year) })
            if tableName = "movies" then item.Url = safeString(entry.video_url)
        end if
        item.AddFields({ ageRating: safeString(entry.age_rating) })
    end for

    if section.GetChildCount() > 0 then root.AppendChild(section)
    return true
end function

function safeString(value as dynamic) as string
    if value = invalid then return ""
    return value.ToStr()
end function
