sub init()
    m.top.functionName = "loadCatalog"
end sub

function fetchPublished(tableName as string, selectFields as string) as dynamic
    request = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    request.SetMessagePort(port)
    request.SetCertificatesFile("common:/certs/ca-bundle.crt")
    request.InitClientCertificates()
    url = SebasPlaySupabaseUrl() + "/rest/v1/" + tableName + "?select=" + selectFields + "&is_published=eq.true&order=created_at.desc&limit=60"
    request.SetUrl(url)
    request.AddHeader("apikey", SebasPlayPublishableKey())
    request.AddHeader("Authorization", "Bearer " + SebasPlayAnonJwt())
    request.AddHeader("Accept", "application/json")

    if request.AsyncGetToString() = false
        m.top.errorMessage = "No se pudo iniciar la conexión con el catálogo."
        return invalid
    end if

    event = wait(9000, port)
    if event = invalid
        request.AsyncCancel()
        m.top.errorMessage = "El catálogo tardó demasiado en responder. Puedes reintentar."
        return invalid
    end if
    if type(event) <> "roUrlEvent"
        m.top.errorMessage = "La conexión devolvió una respuesta inesperada."
        return invalid
    end if

    responseCode = event.GetResponseCode()
    if responseCode < 200 or responseCode >= 300
        m.top.errorMessage = "El catálogo respondió con error HTTP " + responseCode.ToStr() + "."
        return invalid
    end if

    response = event.GetString()
    if response = invalid or response = ""
        m.top.errorMessage = "No hubo respuesta del catálogo SEBAS PLAY."
        return invalid
    end if

    parsed = ParseJson(response)
    if parsed = invalid or type(parsed) <> "roArray"
        m.top.errorMessage = "El catálogo envió datos que Roku no pudo interpretar."
        return invalid
    end if
    return parsed
end function

sub loadCatalog()
    root = CreateObject("roSGNode", "ContentNode")
    root.Title = "SEBAS PLAY"
    m.top.errorMessage = ""
    m.top.progressMessage = "Conectando con el catálogo..."

    m.top.progressMessage = "Cargando películas..."
    movies = fetchPublished("movies", "id,title,synopsis,poster_url,video_url,created_at")
    if movies <> invalid and type(movies) = "roArray" and movies.Count() > 0
        row = root.CreateChild("ContentNode")
        row.Title = "Películas"
        for each entry in movies
            if entry.title <> invalid
                item = row.CreateChild("ContentNode")
                item.Title = entry.title
                if entry.synopsis <> invalid then item.Description = entry.synopsis
                if entry.poster_url <> invalid then item.HDPosterUrl = entry.poster_url
                if entry.video_url <> invalid and entry.video_url <> ""
                    item.Url = entry.video_url
                    item.StreamFormat = "mp4"
                    item.AddFields({ contentType: "movie", contentId: entry.id })
                end if
            end if
        end for
    end if

    m.top.progressMessage = "Cargando televisión en vivo..."
    channels = fetchPublished("live_channels", "id,name,logo_url,category,stream_url,created_at")
    if channels <> invalid and type(channels) = "roArray" and channels.Count() > 0
        row = root.CreateChild("ContentNode")
        row.Title = "Televisión en vivo"
        for each entry in channels
            if entry.name <> invalid
                item = row.CreateChild("ContentNode")
                item.Title = entry.name
                if entry.category <> invalid then item.Description = entry.category
                if entry.logo_url <> invalid then item.HDPosterUrl = entry.logo_url
                if entry.stream_url <> invalid and entry.stream_url <> ""
                    item.Url = entry.stream_url
                    item.StreamFormat = "hls"
                    item.AddFields({ contentType: "episode", contentId: entry.id })
                end if
            end if
        end for
    end if

    m.top.progressMessage = "Cargando series..."
    series = fetchPublished("series", "id,title,synopsis,poster_url,created_at")
    if series <> invalid and type(series) = "roArray" and series.Count() > 0
        row = root.CreateChild("ContentNode")
        row.Title = "Series"
        for each entry in series
            if entry.title <> invalid
                item = row.CreateChild("ContentNode")
                item.Title = entry.title
                if entry.synopsis <> invalid then item.Description = entry.synopsis
                if entry.poster_url <> invalid then item.HDPosterUrl = entry.poster_url
                item.AddFields({ contentType: "series", contentId: entry.id })
            end if
        end for
    end if

    if root.GetChildCount() = 0 and m.top.errorMessage = ""
        m.top.errorMessage = "Catálogo conectado, pero todavía no hay contenido publicado."
    end if
    m.top.catalog = root
    m.top.progressMessage = "Catálogo listo."
end sub
