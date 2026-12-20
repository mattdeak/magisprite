defmodule MagispriteWeb.MediaController do
  @moduledoc """
  Serves stored images to their owner.

  Object keys always start with `user_<id>/`, so ownership is checked by
  comparing that prefix with the signed-in user before touching the disk.
  """
  use MagispriteWeb, :controller

  alias Magisprite.Storage

  def show(conn, %{"path" => segments}) do
    key = Path.join(segments)
    owner_prefix = "user_#{conn.assigns.current_user.id}"

    with [^owner_prefix | _] <- segments,
         {:ok, path} <- Storage.path(key),
         true <- File.regular?(path) do
      conn
      |> put_resp_content_type(MIME.from_path(path), nil)
      |> put_resp_header("cache-control", "private, max-age=86400")
      |> send_file(200, path)
    else
      _ -> send_resp(conn, 404, "Not found")
    end
  end
end
