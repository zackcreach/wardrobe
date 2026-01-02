defmodule Wardrobe.Notifications.WebPush do
  @moduledoc false

  alias Wardrobe.Notifications.PushSubscription

  def price_drop(subscription, product, old_price_cents, new_price_cents) do
    payload =
      Jason.encode!(%{
        title: "Price Drop!",
        body: "#{product.title} dropped from #{format_price(old_price_cents)} to #{format_price(new_price_cents)}",
        icon: product.image_url,
        url: product.url
      })

    send_notification(subscription, payload)
  end

  def target_reached(subscription, product, current_price_cents) do
    payload =
      Jason.encode!(%{
        title: "Target Price Reached!",
        body: "#{product.title} is now #{format_price(current_price_cents)}",
        icon: product.image_url,
        url: product.url
      })

    send_notification(subscription, payload)
  end

  def back_in_stock(subscription, product) do
    payload =
      Jason.encode!(%{
        title: "Back in Stock!",
        body: "#{product.title} is available again",
        icon: product.image_url,
        url: product.url
      })

    send_notification(subscription, payload)
  end

  defp send_notification(%PushSubscription{} = subscription, payload) do
    WebPushEncryption.send_web_push(
      payload,
      build_subscription_map(subscription)
    )
  end

  defp build_subscription_map(%PushSubscription{} = subscription) do
    %{
      endpoint: subscription.endpoint,
      keys: %{
        p256dh: subscription.p256dh_key,
        auth: subscription.auth_key
      }
    }
  end

  defp format_price(nil), do: "N/A"

  defp format_price(cents) when is_integer(cents) do
    dollars = cents / 100
    "$#{:erlang.float_to_binary(dollars, decimals: 2)}"
  end
end
