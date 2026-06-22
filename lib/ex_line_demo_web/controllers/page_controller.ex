defmodule ExLineDemoWeb.PageController do
  use ExLineDemoWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
