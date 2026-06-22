defmodule ExLineDemoWeb.WebhookControllerTest do
  use ExLineDemoWeb.ConnCase, async: false

  @secret "test-channel-secret"

  setup do
    System.put_env("LINE_CHANNEL_SECRET", @secret)
    System.put_env("LINE_CHANNEL_ACCESS_TOKEN", "test-access-token")

    on_exit(fn ->
      System.delete_env("LINE_CHANNEL_SECRET")
      System.delete_env("LINE_CHANNEL_ACCESS_TOKEN")
    end)

    :ok
  end

  defp post_webhook(conn, body, signature) do
    conn
    |> put_req_header("content-type", "application/json")
    |> put_req_header("x-line-signature", signature)
    |> post(~p"/webhook/line", body)
  end

  test "有效簽章 → 回 200", %{conn: conn} do
    body = ~s({"destination":"U123","events":[]})
    signature = ExLine.Webhook.Signature.sign(body, @secret)

    conn = post_webhook(conn, body, signature)
    assert response(conn, 200) == ""
  end

  test "簽章錯誤 → 回 401", %{conn: conn} do
    body = ~s({"destination":"U123","events":[]})

    conn = post_webhook(conn, body, "invalid-signature")
    assert json_response(conn, 401) == %{"error" => "invalid signature"}
  end

  test "沒有簽章 header → 回 401", %{conn: conn} do
    body = ~s({"destination":"U123","events":[]})

    conn =
      conn
      |> put_req_header("content-type", "application/json")
      |> post(~p"/webhook/line", body)

    assert json_response(conn, 401) == %{"error" => "invalid signature"}
  end
end
