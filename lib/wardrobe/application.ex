defmodule Wardrobe.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      WardrobeWeb.Telemetry,
      Wardrobe.Repo,
      {DNSCluster, query: Application.get_env(:wardrobe, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Wardrobe.PubSub},
      # Start a worker by calling: Wardrobe.Worker.start_link(arg)
      # {Wardrobe.Worker, arg},
      # Start to serve requests, typically the last entry
      WardrobeWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Wardrobe.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    WardrobeWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
