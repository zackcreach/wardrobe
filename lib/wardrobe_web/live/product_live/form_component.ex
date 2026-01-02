defmodule WardrobeWeb.ProductLive.FormComponent do
  @moduledoc false
  use WardrobeWeb, :live_component

  alias Wardrobe.Scraper
  alias Wardrobe.Tracking

  @impl true
  def render(assigns) do
    ~H"""
    <div>
      <.header>
        Track New Product
        <:subtitle>Enter a Shopify product URL to start tracking</:subtitle>
      </.header>

      <div class="mt-6">
        <.form for={@url_form} phx-submit="fetch" phx-target={@myself} class="flex gap-2">
          <div class="flex-1">
            <.input
              field={@url_form[:url]}
              type="url"
              placeholder="https://store.com/products/example"
              disabled={@fetching}
              autocomplete="off"
            />
          </div>
          <.button type="submit" disabled={@fetching} phx-disable-with="Fetching...">
            <.icon :if={@fetching} name="hero-arrow-path" class="size-4 mr-1 animate-spin" /> Fetch
          </.button>
        </.form>

        <div :if={@error} class="alert alert-error mt-4">
          <.icon name="hero-exclamation-circle" class="size-5" />
          <span>{@error}</span>
        </div>

        <div :if={@product_data} class="mt-6">
          <div class="flex gap-4 p-4 bg-base-200 rounded-lg">
            <div :if={@product_data.image_url} class="shrink-0">
              <img
                src={@product_data.image_url}
                alt={@product_data.title}
                class="w-24 h-24 object-contain rounded bg-white"
              />
            </div>
            <div class="flex-1 min-w-0">
              <h3 class="font-semibold truncate">{@product_data.title}</h3>
              <p :if={@product_data.vendor} class="text-sm text-base-content/70">
                {@product_data.vendor}
              </p>
            </div>
          </div>

          <.form for={@product_form} phx-submit="save" phx-target={@myself} class="mt-4 space-y-4">
            <.input
              :if={length(@product_data.variants) > 1}
              field={@product_form[:variant_id]}
              type="select"
              label="Variant"
              options={variant_options(@product_data.variants)}
            />

            <div :if={@selected_variant} class="p-3 bg-base-200 rounded-lg">
              <div class="flex items-baseline gap-2">
                <span class="text-lg font-bold">
                  {format_price(@selected_variant.price_cents)}
                </span>
                <span
                  :if={@selected_variant.compare_at_price_cents}
                  class="text-sm text-base-content/50 line-through"
                >
                  {format_price(@selected_variant.compare_at_price_cents)}
                </span>
              </div>
              <p class="text-sm text-base-content/70 mt-1">
                {if @selected_variant.available, do: "In Stock", else: "Out of Stock"}
              </p>
            </div>

            <.input
              field={@product_form[:check_frequency_hours]}
              type="select"
              label="Check frequency"
              options={[
                {"Every hour", 1},
                {"Every 6 hours", 6},
                {"Every 12 hours", 12},
                {"Every 24 hours", 24}
              ]}
            />

            <div class="flex justify-end gap-2 mt-6">
              <.button type="button" phx-click={JS.patch(@navigate)}>
                Cancel
              </.button>
              <.button type="submit" variant="primary" phx-disable-with="Saving...">
                Start Tracking
              </.button>
            </div>
          </.form>
        </div>
      </div>
    </div>
    """
  end

  @impl true
  def mount(socket) do
    socket =
      socket
      |> assign(:url_form, to_form(%{"url" => ""}, as: :url))
      |> assign(:product_form, to_form(%{"variant_id" => "", "check_frequency_hours" => "6"}, as: :product))
      |> assign(:fetching, false)
      |> assign(:error, nil)
      |> assign(:product_data, nil)
      |> assign(:selected_variant, nil)
      |> assign(:parsed_url, nil)

    {:ok, socket}
  end

  @impl true
  def update(%{fetch_result: result}, socket) do
    socket =
      case result do
        {:ok, {product_data, parsed_url}} ->
          first_variant = List.first(product_data.variants)

          socket
          |> assign(:product_data, product_data)
          |> assign(:parsed_url, parsed_url)
          |> assign(:selected_variant, first_variant)
          |> assign(
            :product_form,
            to_form(
              %{
                "variant_id" => to_string(first_variant.id),
                "check_frequency_hours" => "6"
              },
              as: :product
            )
          )
          |> assign(:fetching, false)
          |> assign(:error, nil)

        {:error, :invalid_url} ->
          assign(socket, error: "Please enter a valid URL", fetching: false)

        {:error, :invalid_product_url} ->
          assign(socket, error: "This doesn't look like a Shopify product URL", fetching: false)

        {:error, :product_not_found} ->
          assign(socket, error: "Product not found. Make sure the URL is correct.", fetching: false)

        {:error, _reason} ->
          assign(socket, error: "Failed to fetch product. Please check the URL and try again.", fetching: false)
      end

    {:ok, socket}
  end

  def update(assigns, socket) do
    {:ok, assign(socket, assigns)}
  end

  @impl true
  def handle_event("fetch", %{"url" => %{"url" => url}}, socket) do
    socket = assign(socket, fetching: true, error: nil, product_data: nil, selected_variant: nil)
    send(self(), {:fetch_product, url, socket.assigns.myself})
    {:noreply, socket}
  end

  def handle_event("save", %{"product" => params}, socket) do
    %{
      product_data: product_data,
      selected_variant: selected_variant,
      parsed_url: parsed_url,
      current_scope: current_scope
    } = socket.assigns

    variant_id = params["variant_id"] || to_string(selected_variant.id)

    variant =
      if variant_id == "" do
        selected_variant
      else
        Enum.find(product_data.variants, &(to_string(&1.id) == variant_id))
      end

    attrs = %{
      url: parsed_url.normalized_url,
      variant_id: to_string(variant.id),
      variant_title: variant.title,
      product_handle: parsed_url.handle,
      title: product_data.title,
      image_url: product_data.image_url,
      current_values: Scraper.extract_current_values(variant),
      check_frequency_hours: String.to_integer(params["check_frequency_hours"]),
      last_checked_at: DateTime.utc_now()
    }

    case Tracking.create_product(current_scope.user.id, attrs) do
      {:ok, product} ->
        notify_parent({:saved, product})
        {:noreply, push_patch(socket, to: socket.assigns.navigate)}

      {:error, changeset} ->
        error = format_changeset_error(changeset)
        {:noreply, assign(socket, error: error)}
    end
  end

  defp variant_options(variants) do
    Enum.map(variants, fn variant ->
      label =
        if variant.available do
          "#{variant.title} - #{format_price(variant.price_cents)}"
        else
          "#{variant.title} - #{format_price(variant.price_cents)} (Out of Stock)"
        end

      {label, variant.id}
    end)
  end

  defp format_price(nil), do: "—"

  defp format_price(cents) when is_integer(cents) do
    dollars = cents / 100
    "$#{:erlang.float_to_binary(dollars, decimals: 2)}"
  end

  defp format_changeset_error(changeset) do
    changeset
    |> Ecto.Changeset.traverse_errors(fn {msg, opts} ->
      Regex.replace(~r"%{(\w+)}", msg, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
    |> Enum.map_join("; ", fn {field, errors} -> "#{field}: #{Enum.join(errors, ", ")}" end)
  end

  defp notify_parent(msg), do: send(self(), {__MODULE__, msg})
end
