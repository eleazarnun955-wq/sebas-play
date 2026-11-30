sub init()
    m.top.functionName = "loadCatalog"
end sub

sub loadCatalog()
    root = CreateObject("roSGNode", "ContentNode")
    root.Title = "SEBAS PLAY"
    m.top.errorMessage = ""
    m.top.progressMessage = "Preparando conexión segura..."

    baseUrl = SebasPlaySupabaseUrl()
    key = SebasPlayPublishableKey()
    if baseUrl = "" or key = "" or key = "REPLACE_WITH_SUPABASE_PUBLISHABLE_KEY"
        m.top.errorMessage = "Falta configurar la conexión pública del catálogo."
        m.top.catalog = root
        return
    end if

    okMovies = loadCollection(root, baseUrl, key, "movies", "Películas", "id,title,synopsis,poster_url,release_year,age_rating,video_url")
    okSeries = loadCollection(root, baseUrl, key, "series", "Series", "id,title,synopsis,poster_url,release_year,age_rating")
    okLive = loadCollection(root, baseUrl, key, "live_channels", "TV en vivo", "id,name,logo_url,category,country_code,stream_url")

    if root.GetChildCount() = 0
        m.top.errorMessage = "No pudimos conectar con el catálogo. Revisa Internet o inténtalo de nuevo."
    else
        m.top.errorMessage = ""
    end if
    m.top.catalog = root
    m.top.progressMessage = "Catálogo listo."
end sub

function loadCollection(root as object, baseUrl as string, key as string, tableName as string, sectionTitle as string, fields as string) as boolean
    m.top.progressMessage = "Cargando " + sectionTitle + "..."
    request = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    request.SetMessagePort(port)
    request.SetCertificatesFile("common:/certs/ca-bundle.crt")
    request.InitClientCertificates()
    request.RetainBodyOnError(true)
    request.SetUrl(baseUrl + "/rest/v1/" + tableName + "?select=" + fields + "&is_published=eq.true&order=created_at.desc&limit=40")
    request.AddHeader("apikey", key)
    request.AddHeader("Authorization", "Bearer " + SebasPlayAnonJwt())
    request.AddHeader("Accept", "application/json")

    if request.AsyncGetToString() = false
        return false
    end if

    event = wait(8000, port)
    if event = invalid
        request.AsyncCancel()
        return false
    end if
    if type(event) <> "roUrlEvent"
        return false
    end if
    if event.GetResponseCode() < 200 or event.GetResponseCode() >= 300
        return false
    end if

    response = event.GetString()
    if response = invalid or response = "" then return false
    parsed = ParseJson(response)
    if type(parsed) <> "roArray" then return false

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
