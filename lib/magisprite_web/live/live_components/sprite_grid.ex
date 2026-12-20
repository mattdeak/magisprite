defmodule MagispriteWeb.LiveComponents.SpriteGrid do
  use Phoenix.LiveComponent

  defmodule SpriteInfo do
    @derive Jason.Encoder
    defstruct prompt: "", source: "", size: 0
  end

  def nav_button(assigns) do
    ~H"""
    <button
      id={@id}
      class={@class <> " absolute top-1/2 -translate-y-1/2 transform
    rounded-full bg-gray-100 p-3 text-gray-700
    opacity-40 transition-all duration-300 ease-in-out
    hover:opacity-100 hover:bg-gray-200
    focus:outline-none focus:ring-2 focus:ring-blue-400
    shadow-md"}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  def render(assigns) do
    ~H"""
    <div id="sprite-grid" phx-hook="SpriteGrid" data-sprites={@sprites |> Jason.encode!()}>
      <!-- The actual sprite grid will be handled by JavaScript -->
      <div class="relative flex flex-col items-center">
        <div class="flex h-[400px] w-64 items-center justify-center">
          <.nav_button id="prev-button" class="left-4">
            &#8249;
          </.nav_button>
          <div
            id="sprite-container"
            class="flex h-full flex-col items-center justify-between transition-opacity duration-500 opacity-100"
          >
            <!-- Sprite content will be injected here -->
          </div>
          <.nav_button id="next-button" class="right-4">
            &#8250;
          </.nav_button>
        </div>
        <!-- Zoom Modal -->
        <div
          id="zoom-modal"
          class="hidden fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center"
        >
          <div class="bg-white rounded-lg p-6 relative">
            <button id="close-modal" class="absolute top-2 right-2 text-gray-700">&times;</button>
            <img id="zoomed-image" src="" alt="Zoomed Sprite" class="max-w-full max-h-full pixelated" />
          </div>
        </div>
      </div>
    </div>
    """
  end
end
