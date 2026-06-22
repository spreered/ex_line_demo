defmodule ExLineDemo.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      ExLineDemoWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:ex_line_demo, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: ExLineDemo.PubSub},
      # Supervised async tasks for handling webhook events, so one failing event
      # does not affect the others.
      {Task.Supervisor, name: ExLineDemo.TaskSup},
      # Start to serve requests, typically the last entry
      ExLineDemoWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: ExLineDemo.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    ExLineDemoWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
