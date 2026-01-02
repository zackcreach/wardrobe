defmodule Wardrobe.Repo.Migrations.CreateTrackedProducts do
  use Ecto.Migration

  def change do
    create table(:tracked_products) do
      add :url, :string, null: false
      add :variant_id, :string
      add :variant_title, :string
      add :product_handle, :string
      add :title, :string
      add :image_url, :string
      add :current_values, :map, default: %{}
      add :alert_conditions, :map, default: %{}
      add :currency, :string, default: "USD"
      add :check_frequency_hours, :integer, default: 6
      add :last_checked_at, :utc_datetime_usec
      add :last_error, :text
      add :status, :string, default: "active"
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps()
    end

    create index(:tracked_products, [:user_id])
    create index(:tracked_products, [:status])
    create unique_index(:tracked_products, [:user_id, :url, :variant_id])
  end
end
