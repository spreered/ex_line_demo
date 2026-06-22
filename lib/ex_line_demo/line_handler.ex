defmodule ExLineDemo.LineHandler do
  @moduledoc """
  Handlers for each LINE event.

  Every `handle_event/3` clause maps to one action in `ExLineDemo.LineRouter` and
  replies using the event's `reply_token`, exercising the various ex_line message
  builders and APIs.

  `use ExLine.EventHandler` automatically does `import ExLine.Message`, so builders
  like `text/2` and `sticker/2` can be called directly; `:client` is passed in by
  the router via assigns.
  """
  use ExLine.EventHandler

  require Logger

  alias ExLine.Api.{Bot, Messaging, Profile}
  alias ExLine.Api.Webhook, as: WebhookApi
  alias ExLine.Message.{Action, Flex, Imagemap, Template}

  @sticker_package_id "446"
  @sticker_id "1988"

  # A coupon message needs a real couponId created in the LINE Official Account
  # Manager (the SDK has no coupon-management API yet). Fill this in to test the
  # `coupon` command; left empty, the handler replies with instructions instead.
  @coupon_id ""
  @demo_image_url "https://picsum.photos/1024"
  @demo_thumb_url "https://picsum.photos/300"

  # Video/audio are placeholders; replace with real, publicly accessible HTTPS URLs
  # as noted in the README.
  @demo_video_url "https://example.com/demo/sample.mp4"
  @demo_audio_url "https://example.com/demo/sample.m4a"

  # Command menu, grouped into categories. Each entry is {button_label, command}.
  # The help reply renders this as a tappable Flex carousel; tapping a button sends
  # the command text (Action.message), which routes through the normal text routes.
  @menu [
    {"📨 Messages",
     [
       {"text", "text"},
       {"textV2", "textv2"},
       {"sticker", "sticker"},
       {"image", "image"},
       {"video", "video"},
       {"audio", "audio"},
       {"location", "location"}
     ]},
    {"🧩 Templates / Rich",
     [
       {"imagemap", "imagemap"},
       {"buttons", "buttons"},
       {"confirm", "confirm"},
       {"carousel", "carousel"},
       {"image carousel", "imagecarousel"},
       {"flex", "flex"}
     ]},
    {"⚡ Advanced",
     [
       {"quick reply", "quickreply"},
       {"coupon", "coupon"},
       {"actions", "actions"},
       {"sender", "sender"}
     ]},
    {"🔌 API",
     [
       {"profile", "profile"},
       {"bot info", "bot"},
       {"quota", "quota"},
       {"consumption", "consumption"},
       {"sent", "sent"},
       {"followers", "followers"},
       {"endpoint", "endpoint"},
       {"loading", "loading"}
     ]}
  ]

  # --- plain text / textV2 ---
  def handle_event(:text, %{reply_token: token}, %{client: client}) do
    reply(client, token, text("This is a text message ✅"))
  end

  def handle_event(:textv2, %{reply_token: token}, %{client: client}) do
    reply(
      client,
      token,
      text_v2("This is a textV2 message, supporting mention / emoji substitution ✅")
    )
  end

  # --- sticker ---
  def handle_event(:sticker, %{reply_token: token}, %{client: client}) do
    reply(client, token, sticker(@sticker_package_id, @sticker_id))
  end

  # --- image / video / audio ---
  def handle_event(:image, %{reply_token: token}, %{client: client}) do
    reply(client, token, image(@demo_image_url, @demo_image_url))
  end

  def handle_event(:video, %{reply_token: token}, %{client: client}) do
    reply(client, token, video(@demo_video_url, @demo_image_url))
  end

  def handle_event(:audio, %{reply_token: token}, %{client: client}) do
    # duration is in milliseconds
    reply(client, token, audio(@demo_audio_url, 60_000))
  end

  # --- location ---
  def handle_event(:location, %{reply_token: token}, %{client: client}) do
    reply(
      client,
      token,
      location("LINE Taiwan", "1 Songgao Rd, Xinyi District, Taipei", 25.0359, 121.5681)
    )
  end

  # --- imagemap ---
  # LINE requests images as `base_url/{width}`; picsum supports https://picsum.photos/1040.
  def handle_event(:imagemap, %{reply_token: token}, %{client: client}) do
    base_size = Imagemap.base_size(1040, 1040)

    actions = [
      Imagemap.message_action("Left half: say hello", Imagemap.area(0, 0, 520, 1040)),
      Imagemap.uri_action("https://line.me", Imagemap.area(520, 0, 520, 1040), label: "Open LINE")
    ]

    message = imagemap("https://picsum.photos", "Imagemap demo", base_size, actions)
    reply(client, token, message)
  end

  # --- Template: buttons / confirm / carousel / image_carousel ---
  def handle_event(:buttons, %{reply_token: token}, %{client: client}) do
    actions = [
      Action.message("Say hi", "hi"),
      Action.postback("Send postback", "action=buy&item=demo", display_text: "Buy command sent"),
      Action.uri("Open LINE website", "https://line.me")
    ]

    message =
      Template.buttons("Buttons template: pick an action", actions,
        thumbnail_image_url: @demo_image_url,
        title: "Buttons Demo"
      )

    reply(client, token, message)
  end

  def handle_event(:confirm, %{reply_token: token}, %{client: client}) do
    actions = [Action.message("Yes", "yes"), Action.message("No", "no")]
    reply(client, token, Template.confirm("Do you want to continue?", actions))
  end

  def handle_event(:carousel, %{reply_token: token}, %{client: client}) do
    columns = [
      Template.carousel_column(
        "First card",
        [Action.message("Pick A", "picked A"), Action.uri("Details", "https://line.me")],
        title: "Item A",
        thumbnail_image_url: @demo_image_url
      ),
      Template.carousel_column(
        "Second card",
        [
          Action.postback("Add to cart", "action=add&item=B"),
          Action.uri("Details", "https://line.me")
        ],
        title: "Item B",
        thumbnail_image_url: @demo_thumb_url
      )
    ]

    reply(client, token, Template.carousel(columns))
  end

  def handle_event(:imagecarousel, %{reply_token: token}, %{client: client}) do
    columns = [
      Template.image_carousel_column(
        @demo_image_url,
        Action.message("Image 1", "picked image 1")
      ),
      Template.image_carousel_column(@demo_thumb_url, Action.uri("Open", "https://line.me"))
    ]

    reply(client, token, Template.image_carousel(columns))
  end

  # --- Flex ---
  def handle_event(:flex, %{reply_token: token}, %{client: client}) do
    bubble =
      Flex.bubble(
        header: Flex.box(:vertical, [Flex.text("Flex Demo", weight: "bold", size: "xl")]),
        hero:
          Flex.image(@demo_image_url, size: "full", aspect_ratio: "20:13", aspect_mode: "cover"),
        body:
          Flex.box(:vertical, [
            Flex.text("This is a Flex bubble", weight: "bold", size: "md", wrap: true),
            Flex.separator(margin: "md"),
            Flex.box(:baseline, [
              Flex.text("Status", size: "sm", color: "#aaaaaa", flex: 1),
              Flex.text("Running ✅", size: "sm", color: "#333333", flex: 3)
            ])
          ]),
        footer:
          Flex.box(:vertical, [
            Flex.button(Action.uri("Open LINE", "https://line.me"), style: "primary")
          ])
      )

    reply(client, token, Flex.flex("Flex message", bubble))
  end

  # --- quick reply ---
  def handle_event(:quickreply, %{reply_token: token}, %{client: client}) do
    quick_actions = [
      Action.message("Say hi", "hi"),
      Action.postback("Send postback", "action=qr&from=quickreply", display_text: "Sent"),
      Action.camera("Open camera"),
      Action.location("Send location")
    ]

    message = with_quick_reply(text("Pick one from the quick reply below 👇"), quick_actions)
    reply(client, token, message)
  end

  # --- coupon ---
  def handle_event(:coupon, %{reply_token: token}, %{client: client}) do
    case String.trim(@coupon_id) do
      "" ->
        reply(
          client,
          token,
          text(
            "No coupon configured. Create a coupon in the LINE Official Account Manager, " <>
              "then put its couponId into @coupon_id in lib/ex_line_demo/line_handler.ex " <>
              "and send `coupon` again to test."
          )
        )

      id ->
        reply(client, token, coupon(id))
    end
  end

  # --- actions: one of each action builder (to showcase the builders) ---
  def handle_event(:actions, %{reply_token: token}, %{client: client}) do
    actions = [
      Action.datetimepicker("Pick a date", "action=pick_date", :date),
      Action.camera("Open camera"),
      Action.camera_roll("Pick a photo"),
      Action.clipboard("Copy text", "This text will be copied"),
      Action.richmenu_switch("Switch menu", "menu-alias-b", "action=switch")
    ]

    reply(client, token, Template.buttons("Actions template (showcasing each action)", actions))
  end

  # --- sender ---
  def handle_event(:sender, %{reply_token: token}, %{client: client}) do
    message =
      text("This message has a custom sender name and icon ✅")
      |> with_sender("Demo Bot", @demo_thumb_url)

    reply(client, token, message)
  end

  # --- API: profile / bot / quota / loading ---
  def handle_event(:profile, %{reply_token: token, source: %{user_id: user_id}}, %{client: client})
      when is_binary(user_id) do
    case Profile.get(client, user_id) do
      {:ok, profile} ->
        reply(
          client,
          token,
          text("Hello, #{profile["displayName"]}!\nuserId: #{profile["userId"]}")
        )

      {:error, error} ->
        Logger.error("failed to get profile: #{inspect(error)}")
        reply(client, token, text("Failed to get profile 😢"))
    end
  end

  def handle_event(:profile, %{reply_token: token}, %{client: client}) do
    reply(client, token, text("This source has no userId, so profile is unavailable."))
  end

  def handle_event(:bot, %{reply_token: token}, %{client: client}) do
    case Bot.info(client) do
      {:ok, info} ->
        reply(
          client,
          token,
          text("Bot name: #{info["displayName"]}\nbasicId: #{info["basicId"]}")
        )

      {:error, error} ->
        Logger.error("failed to get bot info: #{inspect(error)}")
        reply(client, token, text("Failed to get bot info 😢"))
    end
  end

  def handle_event(:quota, %{reply_token: token}, %{client: client}) do
    case Messaging.quota(client) do
      {:ok, quota} ->
        reply(client, token, text("Quota type: #{quota["type"]}\nLimit: #{quota["value"]}"))

      {:error, error} ->
        Logger.error("failed to get quota: #{inspect(error)}")
        reply(client, token, text("Failed to get quota 😢"))
    end
  end

  def handle_event(:consumption, %{reply_token: token}, %{client: client}) do
    case Messaging.quota_consumption(client) do
      {:ok, c} ->
        reply(client, token, text("Quota consumption this month: #{c["totalUsage"]}"))

      {:error, error} ->
        Logger.error("failed to get quota consumption: #{inspect(error)}")
        reply(client, token, text("Failed to get quota consumption 😢"))
    end
  end

  def handle_event(:sent, %{reply_token: token}, %{client: client}) do
    # Stats are usually only ready for past days, so query yesterday.
    date = Date.utc_today() |> Date.add(-1) |> Calendar.strftime("%Y%m%d")

    case Messaging.sent_count(client, :push, date) do
      {:ok, r} ->
        reply(
          client,
          token,
          text("Push messages sent on #{date}: #{r["success"]} (status: #{r["status"]})")
        )

      {:error, error} ->
        Logger.error("failed to get sent count: #{inspect(error)}")
        reply(client, token, text("Failed to get sent count 😢"))
    end
  end

  def handle_event(:followers, %{reply_token: token}, %{client: client}) do
    case Profile.followers(client, limit: 1000) do
      {:ok, r} ->
        ids = r["userIds"] || []
        more = if r["next"], do: " (more pages available)", else: ""
        reply(client, token, text("Followers on this page: #{length(ids)}#{more}"))

      {:error, error} ->
        Logger.error("failed to get followers: #{inspect(error)}")
        reply(client, token, text("Failed to get followers 😢 (needs a verified/premium account)"))
    end
  end

  def handle_event(:endpoint, %{reply_token: token}, %{client: client}) do
    with {:ok, ep} <- WebhookApi.get_endpoint(client),
         {:ok, test} <- WebhookApi.test_endpoint(client) do
      reply(
        client,
        token,
        text(
          "Webhook endpoint: #{ep["endpoint"]}\n" <>
            "active: #{ep["active"]}\n" <>
            "test success: #{test["success"]} (statusCode: #{test["statusCode"]})"
        )
      )
    else
      {:error, error} ->
        Logger.error("failed to get/test webhook endpoint: #{inspect(error)}")
        reply(client, token, text("Failed to get/test webhook endpoint 😢"))
    end
  end

  def handle_event(:loading, %{source: %{user_id: user_id}}, %{client: client})
      when is_binary(user_id) do
    # 1. Show the loading indicator immediately (no reply_token needed).
    #    `seconds` is the max duration; it clears as soon as we send a message.
    Messaging.display_loading_animation(client, user_id, 60)

    # 2. Simulate slow work (e.g. calling an LLM or querying a DB). This runs
    #    inside the supervised async task, so it doesn't block the webhook reply.
    Process.sleep(3_000)

    # 3. Push the result once the work is done. When it arrives the loading clears.
    #    Use push (not reply): reply_token is one-time and short-lived, unsuitable
    #    for a delayed response.
    Messaging.push(client, user_id, text("Done! (the 3 seconds were simulated work) ✅"))
  end

  def handle_event(:loading, %{reply_token: token}, %{client: client}) do
    reply(client, token, text("The loading animation only works for a 1-on-1 chat userId."))
  end

  # --- postback ---
  def handle_event(:postback, %{reply_token: token, postback: postback}, %{client: client}) do
    data = postback[:data] || postback["data"]
    reply(client, token, text("Received postback, data = #{data}"))
  end

  # --- follow ---
  def handle_event(:follow, %{reply_token: token}, %{client: client}) do
    reply(client, token, [
      text("Welcome! Tap the menu below to try the different message types 🎉"),
      menu_message()
    ])
  end

  # --- incoming image message ---
  def handle_event(:on_image, %{reply_token: token, message: %{id: id}}, %{client: client}) do
    reply(client, token, text("Received an image, id=#{id}"))
  end

  # --- default / help: a tappable Flex menu of every command ---
  def handle_event(:help, %{reply_token: token}, %{client: client}) when is_binary(token) do
    reply(client, token, menu_message())
  end

  # Skip events without a reply_token (e.g. unfollow, Unknown).
  def handle_event(_action, _event, _assigns), do: :ok

  # --- private ---

  defp reply(client, token, message) do
    case Messaging.reply(client, token, message) do
      {:ok, _} ->
        :ok

      {:error, error} ->
        Logger.error("LINE reply failed: #{inspect(error)}")
        {:error, error}
    end
  end

  # The whole command menu as a single Flex carousel message.
  defp menu_message do
    bubbles = Enum.map(@menu, &menu_bubble/1)
    Flex.flex("Command menu", Flex.carousel(bubbles))
  end

  # Builds one Flex bubble for a {title, items} menu category: a header with the
  # category title and a body of buttons, one per command.
  defp menu_bubble({title, items}) do
    buttons =
      Enum.map(items, fn {label, command} ->
        Flex.button(Action.message(label, command), style: "secondary")
      end)

    Flex.bubble(
      header: Flex.box(:vertical, [Flex.text(title, weight: "bold", size: "lg")]),
      body: Flex.box(:vertical, buttons, spacing: "sm")
    )
  end
end
