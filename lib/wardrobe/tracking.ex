defmodule Wardrobe.Tracking do
  @moduledoc false

  alias Wardrobe.Tracking.Repo, as: TrackingRepo
  alias Wardrobe.Tracking.TrackedProduct

  def list_products_for_user(user_id) do
    TrackingRepo.list_products_for_user(user_id)
  end

  def list_products_due_for_check do
    TrackingRepo.list_products_due_for_check()
  end

  def get_product(id) do
    TrackingRepo.get_product(id)
  end

  def get_product!(id) do
    TrackingRepo.get_product!(id)
  end

  def get_product_with_snapshots(id, limit \\ 100) do
    TrackingRepo.get_product_with_snapshots(id, limit)
  end

  def create_product(user_id, attrs) do
    TrackingRepo.create_product(user_id, attrs)
  end

  def update_product(%TrackedProduct{} = product, attrs) do
    TrackingRepo.update_product(product, attrs)
  end

  def delete_product(%TrackedProduct{} = product) do
    TrackingRepo.delete_product(product)
  end

  def record_snapshot(%TrackedProduct{} = product, values) do
    TrackingRepo.record_snapshot(product, values)
  end

  def get_snapshots(product_id, opts \\ []) do
    TrackingRepo.get_snapshots(product_id, opts)
  end

  def update_values_from_scrape(%TrackedProduct{} = product, scraped_values) do
    now = DateTime.utc_now()

    with {:ok, _snapshot} <- record_snapshot(product, scraped_values) do
      TrackingRepo.update_product_values(product, %{
        current_values: scraped_values,
        last_checked_at: now,
        last_error: nil,
        status: "active"
      })
    end
  end

  def mark_product_error(%TrackedProduct{} = product, error_message) do
    TrackingRepo.update_product_values(product, %{
      last_checked_at: DateTime.utc_now(),
      last_error: error_message,
      status: "error"
    })
  end
end
