defmodule ExLineDemo do
  @moduledoc """
  ExLineDemo keeps the contexts that define your domain
  and business logic.

  Contexts are also responsible for managing your data, regardless
  if it comes from the database, an external API or others.
  """

  @doc """
  Builds an `ExLine.Client` from the channel access token.

  A fresh client is created per webhook request and handed to the router/handler.
  """
  @spec line_client() :: ExLine.Client.t()
  def line_client do
    ExLine.Client.new(access_token: access_token())
  end

  @doc """
  Returns the LINE channel secret, called by `ExLine.Webhook.Plug` to verify the
  signature on each request.

  Passed to the plug as a 1-arity function (`&ExLineDemo.line_secret/1`) so the
  secret is resolved at request time rather than at compile time.
  """
  @spec line_secret(Plug.Conn.t()) :: String.t()
  def line_secret(_conn) do
    channel_secret()
  end

  # Prefer application config (in dev this can live in config/dev.secret.exs),
  # falling back to environment variables (for prod / runtime).
  defp access_token do
    Application.get_env(:ex_line_demo, :line_channel_access_token) ||
      System.fetch_env!("LINE_CHANNEL_ACCESS_TOKEN")
  end

  defp channel_secret do
    Application.get_env(:ex_line_demo, :line_channel_secret) ||
      System.fetch_env!("LINE_CHANNEL_SECRET")
  end
end
