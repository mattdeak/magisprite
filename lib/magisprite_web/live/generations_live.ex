defmodule MagispriteWeb.GenerationsLive do
  use MagispriteWeb, :app_live_view

  alias Magisprite.Generations

  require Logger

  # Increased for better grid layout
  @generations_per_page 16

  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Generations")

    if connected?(socket) do
      current_user = socket.assigns.current_user

      generations =
        Generations.list_user_generations(current_user.id, limit: @generations_per_page)

      {:ok,
       socket
       |> assign(:generations, generations)
       |> assign(:page, 1)
       |> assign(:has_more, length(generations) == @generations_per_page)
       |> assign(:loading, false)}
    else
      {:ok,
       socket
       |> assign(:generations, [])
       |> assign(:page, 1)
       |> assign(:has_more, false)
       |> assign(:loading, true)}
    end
  end

  def render(assigns) do
    ~H"""
    <div class="container mx-auto px-4 py-4 sm:py-8">
      <div class="flex flex-col sm:flex-row sm:items-center gap-4 sm:gap-0 sm:justify-between mb-6 sm:mb-8">
        <h1 class="text-2xl sm:text-3xl font-bold text-white">Your Generations</h1>
        <.link
          navigate={~p"/creator"}
          class="bg-purple-600 hover:bg-purple-700 text-white px-4 py-2 rounded-lg transition flex items-center justify-center space-x-2"
        >
          <.icon name="hero-plus" class="w-5 h-5" />
          <span>Create New</span>
        </.link>
      </div>

      <%= if @loading do %>
        <.loading_skeleton />
      <% else %>
        <%= if Enum.empty?(@generations) do %>
          <.empty_state />
        <% else %>
          <div class="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 xl:grid-cols-4 gap-6">
            <%= for generation <- @generations do %>
              <.generation_item generation={generation} />
            <% end %>
          </div>

          <%= if @has_more do %>
            <div class="mt-8 flex justify-center">
              <button
                phx-click="load_more"
                class="bg-gray-800 text-white px-6 py-3 rounded-lg hover:bg-gray-700 transition flex items-center space-x-2 disabled:opacity-50"
                disabled={@loading}
              >
                <%= if @loading do %>
                  <.icon name="hero-arrow-path" class="w-5 h-5 animate-spin" />
                  <span>Loading...</span>
                <% else %>
                  <span>Load More</span>
                  <.icon name="hero-arrow-down" class="w-5 h-5" />
                <% end %>
              </button>
            </div>
          <% end %>
        <% end %>
      <% end %>
    </div>
    """
  end

  def empty_state(assigns) do
    ~H"""
    <div class="text-center py-12">
      <div class="mx-auto w-24 h-24 bg-gray-800 rounded-full flex items-center justify-center mb-6">
        <.icon name="hero-photo" class="w-12 h-12 text-gray-400" />
      </div>
      <h3 class="text-xl font-semibold text-white mb-2">No generations yet</h3>
      <p class="text-gray-400 mb-6">Start creating your first pixel art sprite!</p>
      <.link
        navigate={~p"/creator"}
        class="inline-flex items-center space-x-2 bg-purple-600 hover:bg-purple-700 text-white px-6 py-3 rounded-lg transition"
      >
        <.icon name="hero-plus" class="w-5 h-5" />
        <span>Create Your First Sprite</span>
      </.link>
    </div>
    """
  end

  def generation_item(assigns) do
    ~H"""
    <div
      id={"generation-#{@generation.id}"}
      class="bg-gray-800 rounded-xl overflow-hidden hover:ring-2 hover:ring-purple-500 transition duration-200"
    >
      <div class="relative group">
        <!-- Main Image Display -->
        <img
          src={Generations.image_url(@generation)}
          alt={@generation.original_prompt}
          class="w-full aspect-square object-cover"
          loading="lazy"
        />
        <!-- Action Overlay -->
        <div class="absolute inset-0 bg-black/60 opacity-0 group-hover:opacity-100 transition-opacity flex flex-col items-center justify-center gap-4">
          <!-- Versions Button at the top -->
          <button
            phx-click={show_modal("versions-#{@generation.id}")}
            class="bg-white/20 text-white px-4 py-2 rounded-lg hover:bg-white/30 transition flex items-center gap-2"
          >
            <.icon name="hero-photo-stack" class="w-5 h-5" />
            <span>View {length(@generation.generation_versions) + 1} Versions</span>
          </button>
          <!-- Other actions in a row below -->
          <div class="flex items-center gap-4">
            <.link
              navigate={~p"/creator?generation_id=#{@generation.id}"}
              class="p-2 bg-white/10 rounded-lg hover:bg-white/20 transition"
              title="Open in Creator"
            >
              <.icon name="hero-paint-brush" class="w-6 h-6 text-white" />
            </.link>

            <a
              href={Generations.image_url(@generation)}
              download
              class="p-2 bg-white/10 rounded-lg hover:bg-white/20 transition"
              title="Download"
            >
              <.icon name="hero-arrow-down-tray" class="w-6 h-6 text-white" />
            </a>
            <button
              phx-click={
                JS.push("delete", value: %{id: @generation.id})
                |> JS.transition("fade-out-scale", to: "#generation-#{@generation.id}")
              }
              class="p-2 bg-white/10 rounded-lg hover:bg-white/20 transition"
              title="Delete"
            >
              <.icon name="hero-trash" class="w-6 h-6 text-white" />
            </button>
          </div>
        </div>
      </div>
      <!-- Generation Info -->
      <div class="p-4">
        <p class="text-sm text-gray-300 line-clamp-2">
          {@generation.original_prompt || @generation.prompt}
        </p>
      </div>
      <!-- Versions Modal -->
      <.modal id={"versions-#{@generation.id}"}>
        <.header>
          <div class="flex flex-col sm:flex-row sm:items-center gap-4 sm:gap-0 sm:justify-between">
            <div>
              <h2 class="text-lg font-semibold text-white">Versions</h2>
              <p class="text-sm text-gray-400 mt-1">
                {@generation.original_prompt || @generation.prompt}
              </p>
            </div>
            <.link
              navigate={~p"/creator?generation_id=#{@generation.id}"}
              class="w-full sm:w-auto bg-purple-600 text-white px-4 py-2 rounded-lg hover:bg-purple-700 transition flex items-center justify-center gap-2"
            >
              <.icon name="hero-plus" class="w-4 h-4" />
              <span>New Version</span>
            </.link>
          </div>
        </.header>
        <div class="mt-6 grid grid-cols-1 md:grid-cols-2 gap-4">
          <!-- Base Version -->
          <.version_card generation={@generation} is_base={true} />
          <!-- Other Versions -->
          <%= for version <- @generation.generation_versions do %>
            <.version_card version={version} is_base={false} />
          <% end %>
        </div>
      </.modal>
    </div>
    """
  end

  def version_card(assigns) do
    ~H"""
    <div
      id={if @is_base, do: "version-base-#{@generation.id}", else: "version-#{@version.id}"}
      class="bg-gray-700 rounded-lg overflow-hidden"
    >
      <div class="relative group">
        <img
          src={Generations.image_url(if @is_base, do: @generation, else: @version)}
          alt={if @is_base, do: "Original", else: "Version #{@version.version_number}"}
          class="w-full aspect-square object-cover"
        />
        <div class="absolute inset-0 bg-black/60 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center gap-2">
          <a
            href={Generations.image_url(if @is_base, do: @generation, else: @version)}
            download
            class="p-2 bg-white/10 rounded-lg hover:bg-white/20 transition"
          >
            <.icon name="hero-arrow-down-tray" class="w-5 h-5 text-white" />
          </a>
          <%= if not @is_base do %>
            <button
              phx-click={
                JS.push("delete_version",
                  value: %{version_id: @version.id}
                )
                |> JS.transition("fade-out-scale", to: "#version-#{@version.id}")
              }
              class="p-2 bg-white/10 rounded-lg hover:bg-white/20 transition"
              title="Delete Version"
            >
              <.icon name="hero-trash" class="w-5 h-5 text-white" />
            </button>
          <% end %>
        </div>
      </div>

      <div class="p-4">
        <div class="flex items-center justify-between mb-2">
          <span class="text-sm font-medium text-white">
            {if @is_base, do: "Original", else: "Version #{@version.version_number}"}
          </span>
          <span class="text-xs text-gray-400">
            <%= if @is_base do %>
              Base
            <% else %>
              {Calendar.strftime(@version.inserted_at, "%Y-%m-%d")}
            <% end %>
          </span>
        </div>

        <div class="grid grid-cols-2 gap-2 text-xs text-gray-400">
          <div class="flex items-center gap-1">
            <.icon name="hero-rectangle-stack" class="w-4 h-4" />
            <%= if @is_base do %>
              <span>Original Size</span>
            <% else %>
              <span>{@version.width}x{@version.height}</span>
            <% end %>
          </div>
          <div class="flex items-center gap-1">
            <.icon name="hero-swatch" class="w-4 h-4" />
            <%= if @is_base do %>
              <span>Original Colors</span>
            <% else %>
              <span>{@version.color_count} colors</span>
            <% end %>
          </div>
        </div>
      </div>
    </div>
    """
  end

  def loading_skeleton(assigns) do
    ~H"""
    <div class="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 xl:grid-cols-4 gap-6">
      <%= for _i <- 1..8 do %>
        <div class="bg-gray-800 rounded-xl overflow-hidden animate-pulse">
          <div class="w-full aspect-square bg-gray-700"></div>
          <div class="p-4">
            <div class="h-4 bg-gray-700 rounded w-3/4"></div>
          </div>
        </div>
      <% end %>
    </div>
    """
  end

  def handle_event("load_more", _params, socket) do
    %{page: page, generations: current_generations} = socket.assigns

    socket =
      socket
      |> assign(:loading, true)
      |> assign(:page, page + 1)

    next_generations =
      Generations.list_user_generations(
        socket.assigns.current_user.id,
        limit: @generations_per_page,
        offset: page * @generations_per_page
      )

    socket =
      socket
      |> assign(:loading, false)
      |> assign(:has_more, length(next_generations) == @generations_per_page)
      |> assign(:generations, current_generations ++ next_generations)

    {:noreply, socket}
  end

  def handle_event("delete", %{"id" => id}, socket) do
    user_id = socket.assigns.current_user.id

    with %{} = generation <- Generations.get_user_generation(user_id, id),
         {:ok, _} <- Generations.delete_generation(generation) do
      {:noreply, update(socket, :generations, &Enum.reject(&1, fn gen -> gen.id == id end))}
    else
      _ -> {:noreply, put_flash(socket, :error, "Could not delete")}
    end
  end

  def handle_event("delete_version", %{"version_id" => id}, socket) do
    user_id = socket.assigns.current_user.id

    with %{} = version <- Generations.get_user_version(user_id, id),
         {:ok, _} <- Generations.delete_generation_version(version) do
      {:noreply,
       update(socket, :generations, fn generations ->
         Enum.map(generations, fn gen ->
           if gen.id == version.generation_id do
             %{gen | generation_versions: Enum.reject(gen.generation_versions, &(&1.id == id))}
           else
             gen
           end
         end)
       end)}
    else
      _ -> {:noreply, put_flash(socket, :error, "Could not delete")}
    end
  end
end
