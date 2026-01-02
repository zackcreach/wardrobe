defmodule Wardrobe.Notifications.Email do
  @moduledoc false

  import Swoosh.Email

  alias Wardrobe.Mailer

  defp sender, do: Application.get_env(:wardrobe, :email_from)

  def price_drop(user, product, old_price_cents, new_price_cents) do
    new()
    |> to(user.email)
    |> from(sender())
    |> subject("Price Drop: #{product.title}")
    |> text_body("""
    Good news! #{product.title} dropped from #{format_price(old_price_cents)} to #{format_price(new_price_cents)}.

    View it here: #{product.url}

    —
    Wardrobe Price Tracker
    """)
    |> Mailer.deliver()
  end

  def target_reached(user, product, current_price_cents) do
    new()
    |> to(user.email)
    |> from(sender())
    |> subject("Target Price Reached: #{product.title}")
    |> text_body("""
    #{product.title} has reached your target price!

    Current price: #{format_price(current_price_cents)}

    View it here: #{product.url}

    —
    Wardrobe Price Tracker
    """)
    |> Mailer.deliver()
  end

  def back_in_stock(user, product) do
    new()
    |> to(user.email)
    |> from(sender())
    |> subject("Back in Stock: #{product.title}")
    |> text_body("""
    #{product.title} is back in stock!

    View it here: #{product.url}

    —
    Wardrobe Price Tracker
    """)
    |> Mailer.deliver()
  end

  defp format_price(nil), do: "N/A"

  defp format_price(cents) when is_integer(cents) do
    dollars = cents / 100
    "$#{:erlang.float_to_binary(dollars, decimals: 2)}"
  end
end
