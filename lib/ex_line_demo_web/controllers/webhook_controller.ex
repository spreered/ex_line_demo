defmodule ExLineDemoWeb.WebhookController do
  @moduledoc """
  LINE webhook entry point.

  The signature has already been verified by `ExLine.Webhook.Plug` (the
  `:line_webhook` pipeline in the router). Here we reply 200 immediately, then
  process each event in a supervised async task, so that one failing event does
  not affect the others nor slow down the fast response LINE expects.
  """
  use ExLineDemoWeb, :controller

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
end
