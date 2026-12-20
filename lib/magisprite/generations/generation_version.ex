defmodule Magisprite.Generations.GenerationVersion do
  alias Magisprite.Generations.Generation
  use Ecto.Schema
  import Ecto.Changeset

  schema "generation_versions" do
    field :version_number, :integer
    field :directory, :string
    field :filename, :string

    field :width, :integer
    field :height, :integer
    field :color_count, :integer
    field :removed_background, :boolean

    belongs_to(:generation, Generation)

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(generation, attrs) do
    generation
    |> cast(attrs, [
      :generation_id,
      :version_number,
      :directory,
      :filename,
      :width,
      :height,
      :color_count,
      :removed_background
    ])
    |> cast_assoc(:generation)
    |> validate_required([:version_number, :directory, :filename])
  end
end
