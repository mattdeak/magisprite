defmodule Magisprite.StorageTest do
  use ExUnit.Case, async: true

  alias Magisprite.Storage

  test "put/2 writes a file that path/1 resolves to" do
    key = "user_1/#{System.unique_integer([:positive])}/base.png"

    assert :ok = Storage.put(key, "data")
    assert {:ok, path} = Storage.path(key)
    assert File.read!(path) == "data"
    assert String.starts_with?(path, Storage.root())
  end

  test "keys cannot escape the storage root" do
    assert Storage.path("../secrets.txt") == :error
    assert Storage.path("/etc/passwd") == :error
    assert Storage.put("user_1/../../oops", "x") == {:error, :invalid_key}
  end

  test "delete_tree/1 removes a directory and its contents" do
    directory = "user_1/#{System.unique_integer([:positive])}"
    :ok = Storage.put(Path.join(directory, "base.png"), "a")
    :ok = Storage.put(Path.join(directory, "versions/1.png"), "b")

    assert :ok = Storage.delete_tree(directory)
    {:ok, path} = Storage.path(directory)
    refute File.exists?(path)
  end

  test "delete/1 ignores missing files" do
    assert :ok = Storage.delete("user_1/does-not-exist.png")
  end
end
