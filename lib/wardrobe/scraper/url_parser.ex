defmodule Wardrobe.Scraper.UrlParser do
  @moduledoc false

  def parse(url) when is_binary(url) do
    with {:ok, uri} <- validate_url(url),
         {:ok, handle} <- extract_handle(uri) do
      {:ok,
       %{
         host: uri.host,
         handle: handle,
         variant_id: extract_variant_id(uri),
         normalized_url: normalize_url(uri, handle)
       }}
    end
  end

  def extract_handle(%URI{path: path}) when is_binary(path) do
    case Regex.run(~r{/products/([^/?#]+)}, path) do
      [_, handle] -> {:ok, handle}
      nil -> {:error, :invalid_product_url}
    end
  end

  def extract_handle(_), do: {:error, :invalid_product_url}

  def extract_variant_id(%URI{query: nil}), do: nil

  def extract_variant_id(%URI{query: query}) do
    query
    |> URI.decode_query()
    |> Map.get("variant")
  end

  def normalize_url(%URI{} = uri, handle) do
    URI.to_string(%{uri | path: "/products/#{handle}", query: nil, fragment: nil})
  end

  def build_json_url(%URI{} = uri, handle) do
    URI.to_string(%{uri | path: "/products/#{handle}.json", query: nil, fragment: nil})
  end

  def build_json_url(url) when is_binary(url) do
    with {:ok, parsed} <- parse(url) do
      uri = URI.parse(url)
      {:ok, build_json_url(uri, parsed.handle)}
    end
  end

  defp validate_url(url) do
    case URI.parse(url) do
      %URI{scheme: scheme, host: host} = uri
      when scheme in ["http", "https"] and is_binary(host) ->
        {:ok, uri}

      _ ->
        {:error, :invalid_url}
    end
  end
end
