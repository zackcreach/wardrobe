defmodule Wardrobe.Tracking.Repo do
  @moduledoc false

  import Ecto.Query

  alias Wardrobe.Repo
  alias Wardrobe.Tracking.ProductSnapshot
  alias Wardrobe.Tracking.TrackedProduct

  def list_products_for_user(user_id) do
    Repo.all(
      from(p in TrackedProduct,
        where: p.user_id == ^user_id,
        order_by: [desc: p.inserted_at]
      )
    )
  end

  def list_products_due_for_check do
    now = DateTime.utc_now()

    Repo.all(
      from(p in TrackedProduct,
        where: p.status == "active",
        where:
          is_nil(p.last_checked_at) or
            fragment(
              "? + make_interval(hours => ?) < ?",
              p.last_checked_at,
              p.check_frequency_hours,
              ^now
            )
      )
    )
  end

  def get_product(id) do
    TrackedProduct
    |> Repo.get(id)
    |> case do
      %TrackedProduct{} = product -> {:ok, product}
      nil -> {:error, :not_found}
    end
  end

  def get_product!(id) do
    Repo.get!(TrackedProduct, id)
  end

  def get_product_with_snapshots(id, limit \\ 100) do
    from(p in TrackedProduct,
      where: p.id == ^id,
      preload: [
        snapshots:
          ^from(s in ProductSnapshot,
            order_by: [desc: s.inserted_at],
            limit: ^limit
          )
      ]
    )
    |> Repo.one()
    |> case do
      %TrackedProduct{} = product -> {:ok, product}
      nil -> {:error, :not_found}
    end
  end

  def create_product(user_id, attrs) do
    %TrackedProduct{}
    |> TrackedProduct.changeset(Map.put(attrs, :user_id, user_id))
    |> Repo.insert()
  end

  def update_product(%TrackedProduct{} = product, attrs) do
    product
    |> TrackedProduct.changeset(attrs)
    |> Repo.update()
  end

  def update_product_values(%TrackedProduct{} = product, attrs) do
    product
    |> TrackedProduct.update_values_changeset(attrs)
    |> Repo.update()
  end

  def delete_product(%TrackedProduct{} = product) do
    Repo.delete(product)
  end

  def record_snapshot(%TrackedProduct{} = product, values) do
    %ProductSnapshot{}
    |> ProductSnapshot.changeset(%{tracked_product_id: product.id, values: values})
    |> Repo.insert()
  end

  def get_snapshots(product_id, opts \\ []) do
    limit = Keyword.get(opts, :limit, 100)

    Repo.all(
      from(s in ProductSnapshot,
        where: s.tracked_product_id == ^product_id,
        order_by: [desc: s.inserted_at],
        limit: ^limit
      )
    )
  end
end
