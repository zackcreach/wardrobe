defmodule Wardrobe.Notifications do
  @moduledoc false

  alias Wardrobe.Accounts.User
  alias Wardrobe.Notifications.Email
  alias Wardrobe.Notifications.Repo, as: NotificationsRepo
  alias Wardrobe.Notifications.WebPush
  alias Wardrobe.Tracking.TrackedProduct

  def list_subscriptions_for_user(user_id) do
    NotificationsRepo.list_subscriptions_for_user(user_id)
  end

  def get_subscription(id) do
    NotificationsRepo.get_subscription(id)
  end

  def create_subscription(user_id, attrs) do
    NotificationsRepo.create_subscription(user_id, attrs)
  end

  def delete_subscription(subscription) do
    NotificationsRepo.delete_subscription(subscription)
  end

  def send_price_drop(%User{} = user, %TrackedProduct{} = product, old_price_cents, new_price_cents) do
    send_based_on_preference(
      user,
      fn -> Email.price_drop(user, product, old_price_cents, new_price_cents) end,
      fn subscription -> WebPush.price_drop(subscription, product, old_price_cents, new_price_cents) end
    )
  end

  def send_target_reached(%User{} = user, %TrackedProduct{} = product, current_price_cents) do
    send_based_on_preference(
      user,
      fn -> Email.target_reached(user, product, current_price_cents) end,
      fn subscription -> WebPush.target_reached(subscription, product, current_price_cents) end
    )
  end

  def send_back_in_stock(%User{} = user, %TrackedProduct{} = product) do
    send_based_on_preference(
      user,
      fn -> Email.back_in_stock(user, product) end,
      fn subscription -> WebPush.back_in_stock(subscription, product) end
    )
  end

  defp send_based_on_preference(%User{notification_preference: preference} = user, email_fn, push_fn) do
    results = []

    results =
      if preference in ["email", "both"] do
        [email_fn.() | results]
      else
        results
      end

    results =
      if preference in ["push", "both"] do
        subscriptions = list_subscriptions_for_user(user.id)
        push_results = Enum.map(subscriptions, push_fn)
        push_results ++ results
      else
        results
      end

    {:ok, results}
  end
end
