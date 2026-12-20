defmodule Magisprite.Generations do
  @moduledoc """
  Creating, versioning and deleting sprite generations.

  A generation is one AI-generated base image. Each time a user resizes or
  re-palettes it in the creator and hits "Save Version", a
  `GenerationVersion` is stored alongside it:

      user_{user_id}/{random_id}/base.webp
      user_{user_id}/{random_id}/versions/1.png
      user_{user_id}/{random_id}/versions/2.png
  """
  import Ecto.Query, warn: false

  alias Magisprite.Generations.{Generation, GenerationVersion}
  alias Magisprite.{ImageGenUtils, LlmUtils, Repo, Storage}

  require Logger

  @doc """
  Generates a new sprite for `user_id` from a free-text prompt.

  The prompt is first rewritten for pixel art (see `Magisprite.LlmUtils`),
  then sent to the image model. The result is downloaded into local storage
  and recorded as a generation.
  """
  @spec generate(integer(), String.t()) :: {:ok, Generation.t()} | {:error, any()}
  def generate(user_id, prompt) do
    with {:ok, pixelified_prompt} <- LlmUtils.get_pixelified_prompt(prompt),
         {:ok, image_url} <- ImageGenUtils.generate_image(pixelified_prompt),
         %{directory: directory, filename: filename} <- new_object_info(user_id, image_url),
         {:ok, _key} <-
           Storage.put_from_url(image_url, Storage.object_key(directory, filename)) do
      create_generation(%{
        user_id: user_id,
        prompt: pixelified_prompt,
        original_prompt: prompt,
        filename: filename,
        directory: directory,
        model: ImageGenUtils.default_model()
      })
    else
      {:error, reason} = error ->
        Logger.error("Generation failed: #{inspect(reason)}")
        error
    end
  end

  defp new_object_info(user_id, image_url) do
    random_id = :crypto.strong_rand_bytes(16) |> Base.url_encode64(padding: false)
    extension = image_url |> URI.parse() |> Map.get(:path) |> to_string() |> Path.extname()

    %{
      directory: "user_#{user_id}/#{random_id}",
      filename: "base" <> if(extension == "", do: ".webp", else: extension)
    }
  end

  def create_generation(%{} = attrs) do
    %Generation{}
    |> Generation.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Lists a user's generations, newest first, with their versions preloaded.

  Accepts `:limit` and `:offset` for pagination.
  """
  def list_user_generations(user_id, opts \\ []) when is_integer(user_id) do
    limit = opts[:limit] || 10
    offset = opts[:offset] || 0

    versions_query = from v in GenerationVersion, order_by: v.version_number

    from(g in Generation,
      where: g.user_id == ^user_id,
      order_by: [desc: g.inserted_at, desc: g.id],
      limit: ^limit,
      offset: ^offset,
      preload: [generation_versions: ^versions_query]
    )
    |> Repo.all()
  end

  @doc "Fetches a generation only if it belongs to `user_id`."
  def get_user_generation(user_id, generation_id) do
    Repo.get_by(Generation, id: generation_id, user_id: user_id)
  end

  @doc "Fetches a version only if its generation belongs to `user_id`."
  def get_user_version(user_id, version_id) do
    from(v in GenerationVersion,
      join: g in assoc(v, :generation),
      where: v.id == ^version_id and g.user_id == ^user_id
    )
    |> Repo.one()
  end

  @doc """
  Stores an edited image as the next version of `generation`.

  `attrs` must contain `:image_data` (PNG bytes) and may contain `width`,
  `height` and `color_count`.
  """
  def add_image_as_version(%{image_data: image_data} = attrs, %Generation{} = generation) do
    Repo.transaction(fn ->
      version_number =
        from(v in GenerationVersion, where: v.generation_id == ^generation.id)
        |> Repo.aggregate(:count)
        |> Kernel.+(1)

      directory = Path.join(generation.directory, "versions")
      filename = "#{version_number}.png"

      changeset =
        GenerationVersion.changeset(
          %GenerationVersion{},
          attrs
          |> Map.delete(:image_data)
          |> Map.merge(%{
            "generation_id" => generation.id,
            "version_number" => version_number,
            "directory" => directory,
            "filename" => filename
          })
        )

      with {:ok, version} <- Repo.insert(changeset),
           :ok <- Storage.put(Storage.object_key(directory, filename), image_data) do
        version
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  @doc "Deletes a generation, its versions and all of its files."
  def delete_generation(%Generation{} = generation) do
    with {:ok, deleted} <- Repo.delete(generation) do
      Storage.delete_tree(generation.directory)
      {:ok, deleted}
    end
  end

  @doc "Deletes a single version and its file."
  def delete_generation_version(%GenerationVersion{} = version) do
    with {:ok, deleted} <- Repo.delete(version) do
      Storage.delete(Storage.object_key(version.directory, version.filename))
      {:ok, deleted}
    end
  end

  @doc "URL from which the owner's browser can load an image."
  def image_url(%{directory: directory, filename: filename}) do
    "/media/" <> Storage.object_key(directory, filename)
  end
end
