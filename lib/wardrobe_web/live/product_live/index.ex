defmodule WardrobeWeb.ProductLive.Index do
  @moduledoc false
  use WardrobeWeb, :live_view

  alias Wardrobe.Tracking
  alias Wardrobe.Tracking.TrackedProduct

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4 mb-6">
        <div>
          <h1 class="text-2xl font-bold">My Products</h1>
          <p class="text-base-content/70">
            Tracking {@product_count} {if @product_count == 1, do: "product", else: "products"}
          </p>
        </div>
        <div class="flex gap-2 w-full sm:w-auto">
          <.button phx-click="refresh_all" phx-disable-with="Refreshing..." class="flex-1 sm:flex-none">
            <.icon name="hero-arrow-path" class="size-4 mr-1" /> Refresh All
          </.button>
          <.button variant="primary" phx-click={JS.patch(~p"/products/new")} class="flex-1 sm:flex-none">
            <.icon name="hero-plus" class="size-4 mr-1" /> Track Product
          </.button>
        </div>
      </div>

      <div :if={@product_count == 0} class="text-center py-12">
        <.icon name="hero-shopping-bag" class="size-12 mx-auto text-base-content/30 mb-4" />
        <h3 class="text-lg font-semibold mb-2">No products yet</h3>
        <p class="text-base-content/70 mb-4">
          Start tracking your first product to get price alerts.
        </p>
        <.button variant="primary" phx-click={JS.patch(~p"/products/new")}>
          <.icon name="hero-plus" class="size-4 mr-1" /> Track Your First Product
        </.button>
      </div>

      <div :if={@product_count > 0} class="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        <.product_card
          :for={{dom_id, product} <- @streams.products}
          id={dom_id}
          product={product}
        />
      </div>

      <.modal
        :if={@live_action == :new}
        id="new-product-modal"
        show
        on_cancel={JS.patch(~p"/products")}
      >
        <.live_component
          module={WardrobeWeb.ProductLive.FormComponent}
          id="new-product-form"
          current_scope={@current_scope}
          action={@live_action}
          navigate={~p"/products"}
        />
      </.modal>
    </Layouts.app>
    """
  end

  attr :id, :string, required: true
  attr :product, TrackedProduct, required: true

  defp product_card(assigns) do
    ~H"""
    <div
      id={@id}
      class="card bg-base-100 shadow-sm border border-base-200 hover:shadow-md transition-shadow"
    >
      <figure :if={@product.image_url} class="h-32 sm:h-48 bg-base-200">
        <img src={@product.image_url} alt={@product.title} class="object-contain h-full w-full p-2" />
      </figure>
      <div class="card-body p-4">
        <h2 class="card-title text-base line-clamp-2">
          {@product.title || "Untitled Product"}
        </h2>
        <p :if={@product.variant_title} class="text-sm text-base-content/70">
          {@product.variant_title}
        </p>

        <div class="flex items-baseline gap-2 mt-2">
          <span class="text-xl font-bold">
            {format_price(@product.current_values["price_cents"], @product.currency)}
          </span>
          <span
            :if={compare_price = @product.current_values["compare_at_price_cents"]}
            class="text-sm text-base-content/50 line-through"
          >
            {format_price(compare_price, @product.currency)}
          </span>
        </div>

        <div class="flex items-center gap-2 mt-1">
          <.stock_badge in_stock={@product.current_values["in_stock"]} />
          <.status_badge status={@product.status} />
        </div>

        <div class="text-xs text-base-content/50 mt-2">
          {format_last_checked(@product.last_checked_at)}
        </div>

        <div class="card-actions justify-end mt-3">
          <.link navigate={~p"/products/#{@product}"} class="btn btn-sm btn-ghost">
            View Details
          </.link>
        </div>
      </div>
    </div>
    """
  end

  attr :in_stock, :boolean, default: nil

  defp stock_badge(%{in_stock: true} = assigns) do
    ~H"""
    <span class="badge badge-success badge-sm">In Stock</span>
    """
  end

  defp stock_badge(%{in_stock: false} = assigns) do
    ~H"""
    <span class="badge badge-error badge-sm">Out of Stock</span>
    """
  end

  defp stock_badge(assigns) do
    ~H"""
    """
  end

  attr :status, :string, required: true

  defp status_badge(%{status: "active"} = assigns), do: ~H""

  defp status_badge(%{status: "paused"} = assigns) do
    ~H"""
    <span class="badge badge-warning badge-sm">Paused</span>
    """
  end

  defp status_badge(%{status: "error"} = assigns) do
    ~H"""
    <span class="badge badge-error badge-sm">Error</span>
    """
  end

  defp status_badge(assigns), do: ~H""

  defp format_price(nil, _currency), do: "—"

  defp format_price(cents, currency) when is_integer(cents) do
    symbol = currency_symbol(currency)
    dollars = cents / 100
    "#{symbol}#{:erlang.float_to_binary(dollars, decimals: 2)}"
  end

  defp format_price(cents, currency) when is_binary(cents) do
    case Integer.parse(cents) do
      {int_cents, _} -> format_price(int_cents, currency)
      :error -> "—"
    end
  end

  defp format_price(_cents, _currency), do: "—"

  defp currency_symbol("USD"), do: "$"
  defp currency_symbol("EUR"), do: "€"
  defp currency_symbol("GBP"), do: "£"
  defp currency_symbol(_), do: "$"

  defp format_last_checked(nil), do: "Never checked"

  defp format_last_checked(datetime) do
    diff = DateTime.diff(DateTime.utc_now(), datetime, :second)

    cond do
      diff < 60 -> "Checked just now"
      diff < 3600 -> "Checked #{div(diff, 60)} min ago"
      diff < 86_400 -> "Checked #{div(diff, 3600)} hr ago"
      true -> "Checked #{div(diff, 86_400)} days ago"
    end
  end

  @impl true
  def mount(_params, _session, socket) do
    user_id = socket.assigns.current_scope.user.id
    products = Tracking.list_products_for_user(user_id)

    socket =
      socket
      |> stream(:products, products)
      |> assign(:product_count, length(products))

    {:ok, socket}
  end

  @impl true
  def handle_params(_params, _url, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event("refresh_all", _params, socket) do
    user_id = socket.assigns.current_scope.user.id
    products = Tracking.list_products_for_user(user_id)

    results =
      Enum.map(products, fn product ->
        refresh_product(product)
      end)

    success_count = Enum.count(results, &match?({:ok, _}, &1))
    error_count = Enum.count(results, &match?({:error, _}, &1))

    socket =
      cond do
        error_count == 0 ->
          put_flash(socket, :info, "Refreshed #{success_count} products")

        success_count == 0 ->
          put_flash(socket, :error, "Failed to refresh all products")

        true ->
          put_flash(socket, :info, "Refreshed #{success_count} products, #{error_count} failed")
      end

    refreshed_products = Tracking.list_products_for_user(user_id)

    socket =
      socket
      |> stream(:products, refreshed_products, reset: true)
      |> assign(:product_count, length(refreshed_products))

    {:noreply, socket}
  end

  def handle_event("delete", %{"id" => id}, socket) do
    case Tracking.get_product(id) do
      {:ok, product} ->
        {:ok, _} = Tracking.delete_product(product)

        socket =
          socket
          |> stream_delete(:products, product)
          |> update(:product_count, &(&1 - 1))
          |> put_flash(:info, "Product deleted")

        {:noreply, socket}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Product not found")}
    end
  end

  @impl true
  def handle_info({WardrobeWeb.ProductLive.FormComponent, {:saved, product}}, socket) do
    socket =
      socket
      |> stream_insert(:products, product, at: 0)
      |> update(:product_count, &(&1 + 1))
      |> put_flash(:info, "Product added successfully")

    {:noreply, socket}
  end

  def handle_info({:fetch_product, url, component_id}, socket) do
    alias Wardrobe.Scraper
    alias Wardrobe.Scraper.UrlParser

    result =
      with {:ok, parsed} <- UrlParser.parse(url),
           {:ok, product_data} <- Scraper.fetch_product(url) do
        {:ok, {product_data, parsed}}
      end

    send_update(component_id, fetch_result: result)
    {:noreply, socket}
  end

  defp refresh_product(product) do
    alias Wardrobe.Scraper

    case Scraper.fetch_variant(product.url, product.variant_id) do
      {:ok, %{selected_variant: variant}} ->
        values = Scraper.extract_current_values(variant)
        Tracking.update_values_from_scrape(product, values)

      {:error, reason} ->
        Tracking.mark_product_error(product, inspect(reason))
    end
  end
end
