defmodule ExLineDemo.LineRouter do
  @moduledoc """
  Routes parsed LINE webhook events to `ExLineDemo.LineHandler`.

  A user sends a specific text command and gets back a message of the matching
  type, exercising every kind of send in ex_line. Routes are declared
  most-specific first with `default` last. The `:client` (messaging client) is
  passed in by `ExLineDemoWeb.WebhookController` via the `call/2` assigns.
  """
  use ExLine.EventRouter

  alias ExLineDemo.LineHandler

  # --- text commands -> various message types ---
  text("text", LineHandler, :text)
  text("textv2", LineHandler, :textv2)
  text("sticker", LineHandler, :sticker)
  text("image", LineHandler, :image)
  text("video", LineHandler, :video)
  text("audio", LineHandler, :audio)
  text("location", LineHandler, :location)
  text("imagemap", LineHandler, :imagemap)
  text("buttons", LineHandler, :buttons)
  text("confirm", LineHandler, :confirm)
  text("carousel", LineHandler, :carousel)
  text("imagecarousel", LineHandler, :imagecarousel)
  text("flex", LineHandler, :flex)
  text("quickreply", LineHandler, :quickreply)
  text("coupon", LineHandler, :coupon)
  text("actions", LineHandler, :actions)
  text("sender", LineHandler, :sender)

  # --- API calls ---
  text("profile", LineHandler, :profile)
  text("bot", LineHandler, :bot)
  text("quota", LineHandler, :quota)
  text("consumption", LineHandler, :consumption)
  text("sent", LineHandler, :sent)
  text("followers", LineHandler, :followers)
  text("endpoint", LineHandler, :endpoint)
  text("loading", LineHandler, :loading)

  # --- postback / other events ---
  postback(_data, LineHandler, :postback)
  follow(LineHandler, :follow)

  # An incoming image message -> report its message id
  message(:image, LineHandler, :on_image)

  # Any other text and unmatched events -> reply with help
  default(LineHandler, :help)
end
