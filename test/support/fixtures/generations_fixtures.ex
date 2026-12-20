defmodule Magisprite.GenerationsFixtures do
  @moduledoc "Test helpers for creating generations without calling any AI APIs."

  alias Magisprite.{Generations, Storage}

  # The smallest valid PNG: a single transparent pixel.
  @png Base.decode64!(
         "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII="
       )

  def png_bytes, do: @png

  def generation_fixture(user, attrs \\ %{}) do
    directory = "user_#{user.id}/#{System.unique_integer([:positive])}"
    :ok = Storage.put(Storage.object_key(directory, "base.png"), @png)

    {:ok, generation} =
      attrs
      |> Enum.into(%{
        user_id: user.id,
        original_prompt: "a tiny knight",
        prompt: "a tiny knight, pixel art",
        model: "test-model",
        directory: directory,
        filename: "base.png"
      })
      |> Generations.create_generation()

    generation
  end
end
