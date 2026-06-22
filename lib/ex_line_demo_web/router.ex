defmodule ExLineDemoWeb.Router do
  use ExLineDemoWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {ExLineDemoWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  # LINE webhook: ExLine.Webhook.Plug verifies the X-Line-Signature header.
  # The secret is resolved at request time via a 1-arity function (lazy lookup).
  pipeline :line_webhook do
    plug ExLine.Webhook.Plug, secret: &ExLineDemo.line_secret/1
  end

  scope "/", ExLineDemoWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  scope "/webhook", ExLineDemoWeb do
    pipe_through :line_webhook

    post "/line", WebhookController, :handle
  end
end
