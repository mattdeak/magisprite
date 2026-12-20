defmodule Magisprite.Generations.Generation do
  alias Magisprite.Generations.GenerationVersion
  alias Magisprite.Accounts.User
  use Ecto.Schema
  import Ecto.Changeset

  @type t :: %__MODULE__{}

  schema "generations" do
    field :prompt, :string
    field :original_prompt, :string
    field :model, :string
    field :directory, :string
    field :filename, :string

    field :object_key, :string, virtual: true

    belongs_to(:user, User)
    has_many(:generation_versions, GenerationVersion)

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(generation, attrs) do
    generation
    |> cast(attrs, [
      :prompt,
      :model,
      :user_id,
      :directory,
      :filename,
      :original_prompt
    ])
    |> cast_assoc(:user)
    |> cast_assoc(:generation_versions)
    |> validate_required([
      :prompt,
      :model,
      :user_id,
      :directory,
      :filename,
      :original_prompt
    ])
    |> put_object_key()
  end

  defp put_object_key(changeset) do
    case changeset do
      %Ecto.Changeset{valid?: true, changes: %{directory: directory, filename: filename}} ->
        put_change(changeset, :object_key, "#{directory}/#{filename}")

      _ ->
        changeset
    end
  end
end
