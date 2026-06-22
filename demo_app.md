請幫我建一個 Phoenix demo app,把本地開發中的 LINE SDK「ex_line」整套 webhook 路由 + 各種訊息發送都接好、能實際跑。

## 背景 / 引入方式
- ex_line(Elixir hex,未發佈)原始碼:/Users/spreered/Documents/self_repo/ex_line,頂層 module `ExLine`。
- demo 建在隔壁:/Users/spreered/Documents/self_repo/ex_line_demo,用 path 依賴 `{:ex_line, path: "../ex_line"}`(本地開發;改 ex_line 原始碼後 demo 端 `mix compile` 會自動重編,不需 deps.get)。
- 建議:`mix phx.new ex_line_demo --no-ecto --no-assets --no-mailer`(Phoenix 會帶入 plug,ex_line 的 Webhook.Plug/BodyReader 才會編譯)。憑證從環境變數讀:`LINE_CHANNEL_ACCESS_TOKEN`、`LINE_CHANNEL_SECRET`。

## webhook 接線(務必照這個)
1. endpoint.ex 的 `Plug.Parsers` 加 body_reader 保留 raw body:
   ```elixir
   plug Plug.Parsers,
     parsers: [:urlencoded, :multipart, :json],
     pass: ["*/*"],
     body_reader: {ExLine.Webhook.BodyReader, :read_body, []},
     json_decoder: Phoenix.json_library()
2. router pipeline 用 ExLine.Webhook.Plug 驗章(secret 從 env);路由 POST /webhook/line。
pipeline :line_webhook do
  plug ExLine.Webhook.Plug, secret: System.fetch_env!("LINE_CHANNEL_SECRET")
end
3. controller:先回 200,再用 supervised async task 逐 event 處理(失敗隔離);把 events 用 ExLine.Webhook.parse/1 解析後丟給 router:
def handle(conn, params) do
  client = ExLineDemo.line_client()
  params["events"]
  |> ExLine.Webhook.parse()
  |> Enum.each(fn event ->
    Task.Supervisor.start_child(ExLineDemo.TaskSup, fn ->
      ExLineDemo.LineRouter.call(event, %{client: client})
    end)
  end)
  send_resp(conn, 200, "")
end
3. (記得在 application.ex 啟動 {Task.Supervisor, name: ExLineDemo.TaskSup}。)

Router + Handler:用「文字指令 → 回覆對應訊息型別」把每種發送都測一遍

建一個 use ExLine.EventRouter 的 router,讓使用者傳特定文字就回對應型別的訊息(reply 用 event 的 reply_token)。請涵蓋:
- text "text" → 回 text 訊息
- text "textv2" → text_v2
- text "sticker" → sticker（用有效 packageId/stickerId，如 "446"/"1988"）
- text "image" → image（用有效 HTTPS 圖,如 https://picsum.photos/1024）
- text "video" / text "audio" → video / audio（用 placeholder HTTPS 媒體 URL，README 註明要換真實 URL）
- text "location" → location
- text "imagemap" → imagemap（用 ExLine.Message.Imagemap.base_size/area/message_action/ur
- text "buttons" → Template.buttons + 幾個 Action（message/postback/uri）
- text "confirm" → Template.confirm
- text "carousel" → Template.carousel（carousel_column）
- text "imagecarousel" → Template.image_carousel（image_carousel_column）
- text "flex" → Flex.flex(bubble(header/hero/body/footer，含 box/text/image/button/separator))
- text "quickreply" → text 訊息 + with_quick_reply（含 message/postback/camera/location
- text "coupon" → coupon（couponId 隨意）
- text "actions" → 一則 buttons，把 datetimepicker / camera / camera_roll / clipboard / richmenu_switch 各放一顆
- text "sender" → text 訊息 + with_sender（自訂 name/iconUrl）
- text "profile" → 呼叫 ExLine.Api.Profile.get(client, event.source.user_id),把回來的 dis
- text "bot" → ExLine.Api.Bot.info,回 text
- text "quota" → ExLine.Api.Messaging.quota,回 text
- text "loading" → ExLine.Api.Messaging.display_loading_animation(client, event.source.us
- postback "..." → 收到 postback 時回 text 顯示 data（示範 postback 流程，配合上面的 post
- follow → 歡迎訊息
- message :image（任意圖片訊息）→ 回「收到圖片，id=...」（從 event.message.id）
- default → 回 help（列出所有可用指令）

handler 用 use ExLine.EventHandler(會自動 import ExLine.Message);發送用 ExLine.Api.Messag_token, message_or_list)。assigns 裡的 :client 由 router 的 before_action 或 controller
傳入。

ex_line 目前可用的介面(請用正確名稱)

- Client:ExLine.Client.new(access_token: ...)
- 發送:ExLine.Api.Messaging.reply/4、push/4、multicast/4、quota/1、quota_consumption/1、sent_count/3、display_loading_animation/3
- 其他 API:ExLine.Api.Profile.get/2、followers/2、ExLine.Api.Bot.info/1、ExLine.Api.Content.get/2(回 binary)/preview/2/transcoding/2
- 訊息 builder(回 map):ExLine.Message 的 text/1,2、text_v2/2、sticker/2、image/2、video/3ap/5、coupon/2、with_quick_reply/2、with_sender/3
- ExLine.Message.Imagemap：base_size/2、area/4、message_action/3、uri_action/3
- ExLine.Message.Template：buttons/3、confirm/3、carousel/2、carousel_column/3、image_carousel/2、image_carousel_column/2
- ExLine.Message.Action：message/2、postback/3、uri/2、datetimepicker/4(mode :date/:time/:datetime)、camera/1、camera_roll/1、location/1、clipboard/2、richmenu_switch/3
- ExLine.Message.Flex：flex/2、bubble/1(opts: header/hero/body/footer/size)、carousel/1、ontal/:baseline)、text/2、image/2、button/2、separator/1- 收訊:ExLine.Webhook.parse/1 → event struct 清單。事件 struct 例:%ExLine.Webhook.Event.Msource, ...}、.Postback{postback: %{data, params}}、.Follow{reply_token,...}。event.source 是 %ExLine.Webhook.Source{type, user_id, group_id, room_id}。event.mesge.Text{text, ...} / .Image{id, ...} 等。
- 路由 macro(use ExLine.EventRouter):text "x"、message :text|:image|:video|:audio|:file|:
"data"、follow、unfollow、join、leave、member_joined、member_left、unsend、beacon、accounlt。順序:specific 在前、default 最後。

使用者自行驗收測試

- README 寫:設環境變數、mix phx.server、用 ngrok http 4000 開 tunnel、把 https://xxx.ngrohannel 的 webhook URL、把自己加測試官方帳號好友;然後傳上面那些指令逐一驗證。
- 確認 mix compile 與 mix test(若有)通過。
- 媒體類(image/video/audio)用可公開存取的 HTTPS URL;影音可先放 placeholder 並在 README 標
