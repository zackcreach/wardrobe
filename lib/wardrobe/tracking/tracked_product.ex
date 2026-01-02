defmodule Wardrobe.Tracking.TrackedProduct do
  @moduledoc false
  use Wardrobe.Schema, prefix: "prod"

  import Ecto.Changeset

  alias Wardrobe.Accounts.User
  alias Wardrobe.Tracking.ProductSnapshot

  @statuses ~w(active paused error)
  @check_frequencies [1, 6, 12, 24]

  schema "tracked_products" do
    field :url, :string
    field :variant_id, :string
    field :variant_title, :string
    field :product_handle, :string
    field :title, :string
    field :image_url, :string
    field :current_values, :map, default: %{}
    field :alert_conditions, :map, default: %{}
    field :currency, :string, default: "USD"
    field :check_frequency_hours, :integer, default: 6
    field :last_checked_at, :utc_datetime_usec
    field :last_error, :string
    field :status, :string, default: "active"

    belongs_to :user, User
    has_many :snapshots, ProductSnapshot

    timestamps()
  end

  def changeset(product, attrs) do
    product
    |> cast(attrs, [
      :url,
      :variant_id,
      :variant_title,
      :product_handle,
      :title,
      :image_url,
      :current_values,
      :alert_conditions,
      :currency,
      :check_frequency_hours,
      :last_checked_at,
      :last_error,
      :status,
      :user_id
    ])
    |> validate_required([:url, :user_id])
    |> validate_inclusion(:status, @statuses)
    |> validate_inclusion(:check_frequency_hours, @check_frequencies)
    |> validate_format(:url, ~r/^https?:\/\//, message: "must be a valid URL")
    |> unique_constraint([:user_id, :url, :variant_id], message: "you are already tracking this product")
    |> foreign_key_constraint(:user_id)
  end

  def update_values_changeset(product, attrs) do
    cast(product, attrs, [:current_values, :last_checked_at, :last_error, :status])
  end
end
