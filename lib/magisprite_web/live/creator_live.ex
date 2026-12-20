defmodule MagispriteWeb.CreatorLive do
  @moduledoc """
  The sprite creator.

  Generation runs with `start_async/3`, so the LiveView stays responsive
  (and shows a loading state) while the model works. Resizing and palette
  reduction happen entirely in the browser in the `PixelCanvas` hook; the
  server only receives the finished PNG when the user saves a version.
  """
  use MagispriteWeb, :app_live_view

  alias Magisprite.Generations

  require Logger

  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Creator")
     |> assign(:generation, nil)
     |> assign(:image_url, nil)
     |> assign(:last_prompt, "")
     |> assign(:generating?, false)
     |> assign(:generate_form, to_form(%{"prompt" => ""}))}
  end

  def handle_params(%{"generation_id" => generation_id}, _uri, socket) do
    user_id = socket.assigns.current_user.id

    case Generations.get_user_generation(user_id, generation_id) do
      nil ->
        {:noreply,
         socket
         |> put_flash(:error, "Image not found")
         |> assign(generation: nil, image_url: nil)}

      generation ->
        {:noreply,
         socket
         |> assign(:generation, generation)
         |> assign(:image_url, Generations.image_url(generation))
         |> assign(:last_prompt, generation.original_prompt)}
    end
  end

  def handle_params(_params, _uri, socket), do: {:noreply, socket}

  def handle_event("generate", %{"prompt" => prompt}, socket) do
    {:noreply, start_generation(socket, String.trim(prompt))}
  end

  def handle_event("regenerate", _params, socket) do
    {:noreply, start_generation(socket, socket.assigns.last_prompt)}
  end

  def handle_event("save_version", %{"image_data_url" => data_url} = params, socket) do
    with %{} = generation <- socket.assigns.generation,
         {:ok, blob, "image/png"} <- data_url_to_blob(data_url),
         attrs =
           params |> Map.take(["width", "height", "color_count"]) |> Map.put(:image_data, blob),
         {:ok, version} <- Generations.add_image_as_version(attrs, generation) do
      {:noreply, put_flash(socket, :info, "Saved as version #{version.version_number}")}
    else
      error ->
        Logger.error("Could not save version: #{inspect(error)}")
        {:noreply, put_flash(socket, :error, "Could not save this version")}
    end
  end

  def handle_async(:generate, {:ok, {:ok, generation}}, socket) do
    {:noreply,
     socket
     |> assign(:generating?, false)
     |> push_navigate(to: ~p"/creator?generation_id=#{generation.id}")}
  end

  def handle_async(:generate, {:ok, {:error, _reason}}, socket) do
    {:noreply,
     socket
     |> assign(:generating?, false)
     |> put_flash(:error, "Generation failed. Check the server log for details.")}
  end

  def handle_async(:generate, {:exit, reason}, socket) do
    Logger.error("Generation task crashed: #{inspect(reason)}")

    {:noreply,
     socket
     |> assign(:generating?, false)
     |> put_flash(:error, "Generation failed. Check the server log for details.")}
  end

  defp start_generation(socket, "") do
    assign(
      socket,
      :generate_form,
      to_form(%{"prompt" => ""}, errors: [prompt: {"can't be blank", []}])
    )
  end

  defp start_generation(%{assigns: %{generating?: true}} = socket, _prompt), do: socket

  defp start_generation(socket, prompt) do
    user_id = socket.assigns.current_user.id

    socket
    |> clear_flash()
    |> assign(:last_prompt, prompt)
    |> assign(:generating?, true)
    |> start_async(:generate, fn -> Generations.generate(user_id, prompt) end)
  end

  @spec data_url_to_blob(String.t()) :: {:ok, binary(), String.t()} | {:error, atom()}
  defp data_url_to_blob(data_url) do
    with [_, mime_type, base64_data] <- Regex.run(~r/^data:(.+);base64,(.+)$/, data_url),
         {:ok, binary} <- Base.decode64(base64_data) do
      {:ok, binary, mime_type}
    else
      _ -> {:error, :invalid_data_url}
    end
  end
end
