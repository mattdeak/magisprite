defmodule MagispriteWeb.Components.FeatureCard do
  use Phoenix.Component

  import MagispriteWeb.CoreComponents

  @moduledoc """
  Renders a feature card with a HeroIcon, title, and description.
  """

  @doc """
  Renders a feature card.

  ## Attributes

    * `:icon` - The name of the HeroIcon to display (e.g., "zap", "palette").
    * `:style` - The style of the HeroIcon (`:outline` or `:solid`). Defaults to `:outline`.
    * `:title` - The title of the feature.
    * `:description` - The description of the feature.
  """
  attr :icon, :string, required: true
  attr :title, :string, required: true
  attr :description, :string, required: true

  def feature_card(assigns) do
    ~H"""
    <div class="flex max-w-xs flex-col items-center rounded-lg bg-gray-800 p-6 text-center shadow-lg transition-shadow duration-300 hover:shadow-xl">
      <div class="mb-4 rounded-full bg-purple-600 p-3">
        <.icon name={@icon} class="h-8 w-8 text-white" />
      </div>
      <h3 class="mb-2 text-xl font-pixel">
        {@title}
      </h3>
      <p class="text-gray-300 font-modern">
        {@description}
      </p>
    </div>
    """
  end
end
