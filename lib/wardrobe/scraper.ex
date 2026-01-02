defmodule Wardrobe.Scraper do
  @moduledoc false

  alias Wardrobe.Scraper.Shopify
  alias Wardrobe.Scraper.UrlParser

  def fetch_product(url) do
    Shopify.fetch_product(url)
  end

  def fetch_variant(url, variant_id) do
    with {:ok, product_data} <- fetch_product(url),
         {:ok, variant} <- Shopify.get_variant_data(product_data, variant_id) do
      {:ok, Map.put(product_data, :selected_variant, variant)}
    end
  end

  def parse_url(url) do
    UrlParser.parse(url)
  end

  def extract_current_values(variant) do
    %{
      price_cents: variant.price_cents,
      compare_at_price_cents: variant.compare_at_price_cents,
      in_stock: variant.available == true
    }
  end
end
