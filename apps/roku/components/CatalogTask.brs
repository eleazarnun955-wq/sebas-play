sub init()
    m.top.functionName = "loadCatalog"
end sub

function fetchPublished(tableName as string, selectFields as string) as dynamic
    request = CreateObject("roUrlTransfer")
    request.SetCertificatesFile("common:/certs/ca-bundle.crt")
    request.InitClientCertificates()
    url = SebasPlaySupabaseUrl() + "/rest/v1/" + tableName + "?select=" + selectFields + "&is_published=eq.true&order=created_at.desc"
    request.SetUrl(url)
    request.AddHeader("apikey", SebasPlayPublishableKey())
    request.AddHeader("Authorization", "Bearer " + SebasPlayPublishableKey())
    request.AddHeader("Accept", "application/json")
    response = request.GetToString()
    if response = invalid or response = "" then return invalid
    return ParseJson(response)
end function

sub loadCatalog()
    root = CreateObject("roSGNode", "ContentNode")
    root.Title = "SEBAS PLAY"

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
                if entry.video_url <> invalid then
                    item.Url = entry.video_url
                    item.StreamFormat = "mp4"
                    item.AddFields({ contentType: "movie", contentId: entry.id })
                end if
            end if
        end for
    end if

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
                if entry.stream_url <> invalid then
                    item.Url = entry.stream_url
                    item.StreamFormat = "hls"
                    item.AddFields({ contentType: "episode", contentId: entry.id })
                end if
            end if
        end for
    end if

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

    if root.GetChildCount() = 0
        m.top.errorMessage = "No hay títulos publicados o no se pudo consultar el catálogo."
    else
        m.top.errorMessage = ""
    end if
    m.top.catalog = root
end sub