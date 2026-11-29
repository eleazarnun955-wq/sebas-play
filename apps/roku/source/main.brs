sub Main(args as dynamic)
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.SetMessagePort(port)
    scene = screen.CreateScene("HomeScene")

    ' Roku ECP launch arguments may carry the laptop URL and token.
    ' If Android did not pass them, HomeScene asks for them on the TV.
    if args <> invalid
        if args.DoesExist("serverUrl") then scene.serverUrl = args.serverUrl
        if args.DoesExist("serverurl") then scene.serverUrl = args.serverurl
        if args.DoesExist("server") then scene.serverUrl = args.server
        if args.DoesExist("token") then scene.accessToken = args.token
        if args.DoesExist("access_token") then scene.accessToken = args.access_token
    end if

    screen.Show()
    while true
        msg = wait(0, port)
        if type(msg) = "roSGScreenEvent"
            if msg.isScreenClosed() then return
        end if
    end while
end sub
