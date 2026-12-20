defmodule Magisprite.Repo do
  use Ecto.Repo,
    otp_app: :magisprite,
    adapter: Ecto.Adapters.Postgres
end
