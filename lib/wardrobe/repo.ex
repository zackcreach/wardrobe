defmodule Wardrobe.Repo do
  use Ecto.Repo,
    otp_app: :wardrobe,
    adapter: Ecto.Adapters.Postgres
end
