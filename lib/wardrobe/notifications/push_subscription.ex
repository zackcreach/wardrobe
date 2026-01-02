defmodule Wardrobe.Notifications.PushSubscription do
  @moduledoc false
  use Wardrobe.Schema, prefix: "push"

  import Ecto.Changeset

  alias Wardrobe.Accounts.User

  schema "push_subscriptions" do
    field :endpoint, :string
    field :p256dh_key, :string
    field :auth_key, :string
    field :user_agent, :string

    belongs_to :user, User

    timestamps()
  end

  def changeset(subscription, attrs) do
    subscription
    |> cast(attrs, [:endpoint, :p256dh_key, :auth_key, :user_agent, :user_id])
    |> validate_required([:endpoint, :p256dh_key, :auth_key, :user_id])
    |> unique_constraint(:endpoint)
    |> foreign_key_constraint(:user_id)
  end
end
