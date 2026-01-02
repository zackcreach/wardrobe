defmodule Wardrobe.Repo.Migrations.CreateProductSnapshots do
  use Ecto.Migration

  def change do
    create table(:product_snapshots) do
      add :values, :map, null: false
      add :tracked_product_id, references(:tracked_products, on_delete: :delete_all), null: false

      timestamps(updated_at: false)
    end

    create index(:product_snapshots, [:tracked_product_id])
    create index(:product_snapshots, [:inserted_at])
  end
end
