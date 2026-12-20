defmodule Magisprite.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      MagispriteWeb.Telemetry,
      Magisprite.Repo,
      {Phoenix.PubSub, name: Magisprite.PubSub},
      # Start to serve requests, typically the last entry
      MagispriteWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: Magisprite.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    MagispriteWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
