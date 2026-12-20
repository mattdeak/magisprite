defmodule Magisprite.Repo.Migrations.CreateGenerations do
  use Ecto.Migration

  def change do
    create table(:generations) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :original_prompt, :text
      add :prompt, :text, null: false
      add :model, :text
      add :directory, :string, null: false
      add :filename, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:generations, [:user_id])
    create unique_index(:generations, [:user_id, :directory, :filename])

    create table(:generation_versions) do
      add :generation_id, references(:generations, on_delete: :delete_all), null: false
      add :version_number, :integer, null: false
      add :directory, :string, null: false
      add :filename, :string, null: false
      add :width, :integer
      add :height, :integer
      add :color_count, :integer
      add :removed_background, :boolean

      timestamps(type: :utc_datetime)
    end

    create unique_index(:generation_versions, [:generation_id, :version_number])
  end
end
