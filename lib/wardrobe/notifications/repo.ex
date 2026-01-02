defmodule Wardrobe.Notifications.Repo do
  @moduledoc false

  import Ecto.Query

  alias Wardrobe.Notifications.PushSubscription
  alias Wardrobe.Repo

  def list_subscriptions_for_user(user_id) do
    Repo.all(
      from(s in PushSubscription,
        where: s.user_id == ^user_id,
        order_by: [desc: s.inserted_at]
      )
    )
  end

  def get_subscription(id) do
    PushSubscription
    |> Repo.get(id)
    |> case do
      %PushSubscription{} = subscription -> {:ok, subscription}
      nil -> {:error, :not_found}
    end
  end

  def get_subscription_by_endpoint(endpoint) do
    PushSubscription
    |> Repo.get_by(endpoint: endpoint)
    |> case do
      %PushSubscription{} = subscription -> {:ok, subscription}
      nil -> {:error, :not_found}
    end
  end

  def create_subscription(user_id, attrs) do
    %PushSubscription{}
    |> PushSubscription.changeset(Map.put(attrs, :user_id, user_id))
    |> Repo.insert()
  end

  def delete_subscription(%PushSubscription{} = subscription) do
    Repo.delete(subscription)
  end

  def delete_subscription_by_endpoint(endpoint) do
    case get_subscription_by_endpoint(endpoint) do
      {:ok, subscription} -> delete_subscription(subscription)
      error -> error
    end
  end
end
