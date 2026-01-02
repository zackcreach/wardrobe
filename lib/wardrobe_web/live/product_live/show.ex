defmodule WardrobeWeb.ProductLive.Show do
  @moduledoc false
  use WardrobeWeb, :live_view

  alias Wardrobe.Scraper
  alias Wardrobe.Tracking

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="mb-4">
        <.link navigate={~p"/products"} class="btn btn-ghost btn-sm">
          <.icon name="hero-arrow-left" class="size-4" /> Back to Products
        </.link>
      </div>

      <div class="grid gap-6 lg:grid-cols-3">
        <div class="lg:col-span-2 space-y-6 order-2 lg:order-1">
          <div class="card bg-base-100 shadow-sm border border-base-200">
            <div class="card-body">
              <div class="flex flex-col sm:flex-row gap-4 sm:gap-6">
                <div :if={@product.image_url} class="shrink-0">
                  <img
                    src={@product.image_url}
                    alt={@product.title}
                    class="w-24 h-24 sm:w-32 sm:h-32 object-contain rounded-lg bg-base-200 p-2"
                  />
                </div>
                <div class="flex-1 min-w-0">
                  <h1 class="text-2xl font-bold">{@product.title || "Untitled Product"}</h1>
                  <p :if={@product.variant_title} class="text-base-content/70 mt-1">
                    {@product.variant_title}
                  </p>

                  <div class="flex items-baseline gap-3 mt-4">
                    <span class="text-3xl font-bold">
                      {format_price(@product.current_values["price_cents"], @product.currency)}
                    </span>
                    <span
                      :if={compare_price = @product.current_values["compare_at_price_cents"]}
                      class="text-lg text-base-content/50 line-through"
                    >
                      {format_price(compare_price, @product.currency)}
                    </span>
                  </div>

                  <div class="flex items-center gap-2 mt-2">
                    <.stock_badge in_stock={@product.current_values["in_stock"]} />
                    <.status_badge status={@product.status} />
                  </div>

                  <div class="mt-4">
                    <a
                      href={build_product_url(@product)}
                      target="_blank"
                      class="btn btn-primary btn-sm"
                    >
                      <.icon name="hero-arrow-top-right-on-square" class="size-4" /> View in Store
                    </a>
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div class="card bg-base-100 shadow-sm border border-base-200">
            <div class="card-body">
              <h2 class="card-title">Price History</h2>
              <div
                id="price-chart"
                phx-hook="PriceChart"
                data-snapshots={Jason.encode!(chart_data(@snapshots, @product.currency))}
                class="h-40 sm:h-64"
              >
                <div class="flex items-center justify-center h-full text-base-content/50">
                  Loading chart...
                </div>
              </div>
            </div>
          </div>

          <div class="card bg-base-100 shadow-sm border border-base-200">
            <div class="card-body">
              <h2 class="card-title">Recent Snapshots</h2>
              <div class="overflow-x-auto">
                <table class="table table-sm">
                  <thead>
                    <tr>
                      <th>Date</th>
                      <th>Price</th>
                      <th>Stock</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr :for={snapshot <- Enum.take(@snapshots, 10)}>
                      <td class="text-sm">{format_datetime(snapshot.inserted_at)}</td>
                      <td>{format_price(snapshot.values["price_cents"], @product.currency)}</td>
                      <td>
                        <.stock_badge in_stock={snapshot.values["in_stock"]} />
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        </div>

        <div class="space-y-6 order-1 lg:order-2">
          <div class="card bg-base-100 shadow-sm border border-base-200">
            <div class="card-body">
              <h2 class="card-title">Actions</h2>
              <div class="space-y-2">
                <.button
                  phx-click="check_now"
                  phx-disable-with="Checking..."
                  class="w-full"
                >
                  <.icon name="hero-arrow-path" class="size-4" /> Check Price Now
                </.button>

                <.button
                  :if={@product.status == "active"}
                  phx-click="pause"
                  class="w-full"
                >
                  <.icon name="hero-pause" class="size-4" /> Pause Tracking
                </.button>

                <.button
                  :if={@product.status == "paused"}
                  phx-click="resume"
                  class="w-full"
                >
                  <.icon name="hero-play" class="size-4" /> Resume Tracking
                </.button>

                <.button
                  phx-click="delete"
                  data-confirm="Are you sure you want to delete this product?"
                  class="w-full btn-error"
                >
                  <.icon name="hero-trash" class="size-4" /> Delete Product
                </.button>
              </div>
            </div>
          </div>

          <div class="card bg-base-100 shadow-sm border border-base-200">
            <div class="card-body">
              <h2 class="card-title">Settings</h2>

              <.form for={@settings_form} phx-change="update_settings" class="space-y-4">
                <.input
                  field={@settings_form[:check_frequency_hours]}
                  type="select"
                  label="Check frequency"
                  options={[
                    {"Every hour", 1},
                    {"Every 6 hours", 6},
                    {"Every 12 hours", 12},
                    {"Every 24 hours", 24}
                  ]}
                />
              </.form>

              <div class="text-sm text-base-content/50 mt-2">
                {format_last_checked(@product.last_checked_at)}
              </div>

              <div :if={@product.last_error} class="alert alert-error mt-2 text-sm">
                {@product.last_error}
              </div>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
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

  defp stock_badge(assigns), do: ~H""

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
      diff < 60 -> "Last checked just now"
      diff < 3600 -> "Last checked #{div(diff, 60)} min ago"
      diff < 86_400 -> "Last checked #{div(diff, 3600)} hr ago"
      true -> "Last checked #{div(diff, 86_400)} days ago"
    end
  end

  defp format_datetime(datetime) do
    Calendar.strftime(datetime, "%b %d, %Y %I:%M %p")
  end

  defp build_product_url(product) do
    if product.variant_id do
      "#{product.url}?variant=#{product.variant_id}"
    else
      product.url
    end
  end

  defp chart_data(snapshots, currency) do
    snapshots
    |> Enum.reverse()
    |> Enum.map(fn snapshot ->
      %{
        date: DateTime.to_iso8601(snapshot.inserted_at),
        price: snapshot.values["price_cents"],
        price_formatted: format_price(snapshot.values["price_cents"], currency)
      }
    end)
  end

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Tracking.get_product_with_snapshots(id) do
      {:ok, product} ->
        snapshots = Tracking.get_snapshots(product.id)

        socket =
          socket
          |> assign(:product, product)
          |> assign(:snapshots, snapshots)
          |> assign(
            :settings_form,
            to_form(%{
              "check_frequency_hours" => to_string(product.check_frequency_hours)
            })
          )

        {:ok, socket}

      {:error, :not_found} ->
        socket =
          socket
          |> put_flash(:error, "Product not found")
          |> redirect(to: ~p"/products")

        {:ok, socket}
    end
  end

  @impl true
  def handle_event("check_now", _params, socket) do
    product = socket.assigns.product

    case Scraper.fetch_variant(product.url, product.variant_id) do
      {:ok, %{selected_variant: variant}} ->
        values = Scraper.extract_current_values(variant)
        {:ok, updated_product} = Tracking.update_values_from_scrape(product, values)
        snapshots = Tracking.get_snapshots(updated_product.id)

        socket =
          socket
          |> assign(:product, updated_product)
          |> assign(:snapshots, snapshots)
          |> put_flash(:info, "Price checked successfully")
          |> push_event("update-chart", %{snapshots: chart_data(snapshots, updated_product.currency)})

        {:noreply, socket}

      {:error, reason} ->
        {:ok, updated_product} = Tracking.mark_product_error(product, inspect(reason))

        socket =
          socket
          |> assign(:product, updated_product)
          |> put_flash(:error, "Failed to check price")

        {:noreply, socket}
    end
  end

  def handle_event("pause", _params, socket) do
    {:ok, product} = Tracking.update_product(socket.assigns.product, %{status: "paused"})

    socket =
      socket
      |> assign(:product, product)
      |> put_flash(:info, "Tracking paused")

    {:noreply, socket}
  end

  def handle_event("resume", _params, socket) do
    {:ok, product} = Tracking.update_product(socket.assigns.product, %{status: "active"})

    socket =
      socket
      |> assign(:product, product)
      |> put_flash(:info, "Tracking resumed")

    {:noreply, socket}
  end

  def handle_event("delete", _params, socket) do
    {:ok, _} = Tracking.delete_product(socket.assigns.product)

    socket =
      socket
      |> put_flash(:info, "Product deleted")
      |> push_navigate(to: ~p"/products")

    {:noreply, socket}
  end

  def handle_event("update_settings", %{"check_frequency_hours" => frequency}, socket) do
    {:ok, product} =
      Tracking.update_product(socket.assigns.product, %{
        check_frequency_hours: String.to_integer(frequency)
      })

    socket =
      socket
      |> assign(:product, product)
      |> assign(:settings_form, to_form(%{"check_frequency_hours" => frequency}))

    {:noreply, socket}
  end
end
