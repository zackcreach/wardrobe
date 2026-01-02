defmodule Wardrobe.Scraper.Shopify do
  @moduledoc false

  alias Wardrobe.Scraper.UrlParser

  def fetch_product(url) do
    with {:ok, json_url} <- UrlParser.build_json_url(url),
         {:ok, response} <- make_request(json_url) do
      parse_response(response)
    end
  end

  def get_variant_data(product_data, nil) do
    case product_data.variants do
      [single_variant] -> {:ok, single_variant}
      _multiple -> {:error, :variant_required}
    end
  end

  def get_variant_data(product_data, variant_id) do
    variant_id_string = to_string(variant_id)

    case Enum.find(product_data.variants, &(to_string(&1.id) == variant_id_string)) do
      nil -> {:error, :variant_not_found}
      variant -> {:ok, variant}
    end
  end

  defp make_request(url) do
    case Req.get(url, headers: [{"accept", "application/json"}]) do
      {:ok, %Req.Response{status: 200, body: body}} ->
        {:ok, body}

      {:ok, %Req.Response{status: 404}} ->
        {:error, :product_not_found}

      {:ok, %Req.Response{status: status}} ->
        {:error, {:http_error, status}}

      {:error, reason} ->
        {:error, {:request_failed, reason}}
    end
  end

  defp parse_response(%{"product" => product}) do
    {:ok, normalize_product(product)}
  end

  defp parse_response(_), do: {:error, :invalid_response}

  defp normalize_product(product) do
    %{
      title: product["title"],
      handle: product["handle"],
      vendor: product["vendor"],
      product_type: product["product_type"],
      image_url: get_in(product, ["image", "src"]) || get_first_image(product),
      variants: Enum.map(product["variants"] || [], &normalize_variant/1)
    }
  end

  defp get_first_image(%{"images" => [%{"src" => src} | _]}), do: src
  defp get_first_image(_), do: nil

  defp normalize_variant(variant) do
    %{
      id: variant["id"],
      title: variant["title"],
      price: variant["price"],
      price_cents: parse_price_to_cents(variant["price"]),
      compare_at_price: variant["compare_at_price"],
      compare_at_price_cents: parse_price_to_cents(variant["compare_at_price"]),
      available: variant["available"],
      sku: variant["sku"],
      inventory_quantity: variant["inventory_quantity"]
    }
  end

  defp parse_price_to_cents(nil), do: nil

  defp parse_price_to_cents(price) when is_binary(price) do
    case Float.parse(price) do
      {float_price, _} -> round(float_price * 100)
      :error -> nil
    end
  end

  defp parse_price_to_cents(price) when is_number(price) do
    round(price * 100)
  end
end
