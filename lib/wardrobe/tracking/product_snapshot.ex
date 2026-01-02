defmodule Wardrobe.Tracking.ProductSnapshot do
  @moduledoc false
  use Wardrobe.Schema, prefix: "snap"

  import Ecto.Changeset

  alias Wardrobe.Tracking.TrackedProduct

  schema "product_snapshots" do
    field :values, :map

    belongs_to :tracked_product, TrackedProduct

    timestamps(updated_at: false)
  end

  def changeset(snapshot, attrs) do
    snapshot
    |> cast(attrs, [:values, :tracked_product_id])
    |> validate_required([:values, :tracked_product_id])
    |> foreign_key_constraint(:tracked_product_id)
  end
end
