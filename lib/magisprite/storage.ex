defmodule Magisprite.Storage do
  @moduledoc """
  Stores generated images on the local filesystem.

  Every image is addressed by an object key such as
  `user_1/Zx8b.../base.webp` or `user_1/Zx8b.../versions/2.png`. Keys are
  relative to the storage root, which defaults to `./uploads` and can be
  changed with the `STORAGE_DIR` environment variable.

  Files are never served directly from disk: `MagispriteWeb.MediaController`
  checks that the requesting user owns the key before sending the file.
  """

  require Logger

  @doc "Absolute path of the storage root directory."
  def root do
    Application.get_env(:magisprite, __MODULE__, [])
    |> Keyword.get(:root, "uploads")
    |> Path.expand()
  end

  @doc "Builds an object key from a directory and a filename."
  def object_key(directory, filename) when is_binary(directory) and is_binary(filename) do
    Path.join(directory, filename)
  end

  @doc """
  Returns the absolute path for a key, or `:error` if the key would escape
  the storage root (for example by containing `..`).
  """
  def path(key) when is_binary(key) do
    case Path.safe_relative(key) do
      {:ok, relative} -> {:ok, Path.join(root(), relative)}
      :error -> :error
    end
  end

  @doc "Writes binary data to the given key, creating directories as needed."
  def put(key, data) when is_binary(data) do
    with {:ok, path} <- path(key),
         :ok <- File.mkdir_p(Path.dirname(path)),
         :ok <- File.write(path, data) do
      :ok
    else
      :error ->
        {:error, :invalid_key}

      {:error, reason} ->
        Logger.error("Failed to store #{key}: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @doc "Downloads a remote file (such as a model output URL) and stores it under `key`."
  def put_from_url(url, key) do
    with {:ok, data} <- download(url),
         :ok <- put(key, data) do
      {:ok, key}
    end
  end

  @doc "Deletes a single key. Missing files are not an error."
  def delete(key) do
    with {:ok, path} <- path(key) do
      case File.rm(path) do
        :ok -> :ok
        {:error, :enoent} -> :ok
        error -> error
      end
    end
  end

  @doc "Deletes a directory key and everything beneath it."
  def delete_tree(directory) do
    with {:ok, path} <- path(directory),
         {:ok, _} <- File.rm_rf(path) do
      :ok
    else
      :error -> {:error, :invalid_key}
      {:error, reason, _file} -> {:error, reason}
    end
  end

  defp download(url) do
    options = Application.get_env(:magisprite, __MODULE__, [])[:req_options] || []

    case Req.get(url, [receive_timeout: 30_000, decode_body: false] ++ options) do
      {:ok, %Req.Response{status: 200, body: body}} ->
        {:ok, body}

      {:ok, %Req.Response{status: status}} ->
        Logger.error("Download of #{url} returned HTTP #{status}")
        {:error, {:http_status, status}}

      {:error, reason} ->
        Logger.error("Download of #{url} failed: #{inspect(reason)}")
        {:error, reason}
    end
  end
end
