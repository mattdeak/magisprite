defmodule MagispriteWeb.LandingLive do
  alias MagispriteWeb.Nav
  alias MagispriteWeb.LiveComponents.SpriteGrid.SpriteInfo
  alias MagispriteWeb.Components.FeatureCard

  use MagispriteWeb, :app_live_view

  def mount(_params, _session, socket) do
    {:ok, assign(socket, sprites: fetch_placeholder_sprites(), page_title: "Magisprite")}
  end

  def render(assigns) do
    ~H"""
    <Nav.nav current_user={@current_user} />
    <div class="flex min-h-screen flex-col overflow-x-hidden bg-gradient-to-b from-purple-900 via-gray-900 to-black text-white">
      <div class="flex flex-grow flex-col ">
        <!-- Hero Section -->
        <.hero_section sprites={@sprites} />
        <div class="bg-gray-900 md:p-16">
          <!-- Features Section -->
          <.features />
          <!-- Why Choose Magisprite Section -->
          <div class="bg-gray-900 py-16">
            <div class="container mx-auto px-4">
              <h2 class="mb-12 text-center text-4xl">
                How it works
              </h2>
              <div class="space-y-16">
                <!-- Feature 1 -->
                <div class="flex flex-col items-center md:flex-row md:space-x-8">
                  <div class="md:w-1/2">
                    <img
                      src={~p"/images/examples/dragon.png"}
                      alt="A pixel-art dragon breathing fire on a cloud"
                      class="mx-auto w-64 rounded-lg [image-rendering:pixelated]"
                    />
                  </div>
                  <div class="mt-8 text-center md:mt-0 md:w-1/2 md:text-left">
                    <h3 class="mb-4 text-2xl">
                      Real sprite sizes
                    </h3>
                    <p>
                      Prompts are rewritten for pixel art and sent to an image
                      model, then the result is downsampled in the browser to
                      true sprite sizes (128, 256 or 512 pixels) with smoothing
                      turned off, so every pixel stays crisp.
                    </p>
                  </div>
                </div>
                <!-- Feature 2 -->
                <div class="flex flex-col items-center md:flex-row-reverse md:space-x-8 md:space-x-reverse">
                  <div class="md:w-1/2">
                    <img
                      src={~p"/images/examples/wizard.png"}
                      alt="A pixel-art wizard casting lightning"
                      class="mx-auto w-64 rounded-lg [image-rendering:pixelated]"
                    />
                  </div>
                  <div class="mt-8 text-center md:mt-0 md:w-1/2 md:text-left">
                    <h3 class="mb-4 text-2xl">
                      Small, usable palettes
                    </h3>
                    <p>
                      Colour quantisation reduces each sprite to a palette you
                      choose, from 2 to 256 colours. Every edit can be saved as
                      a version, so you can compare and download each one.
                    </p>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
    """
  end

  def hero_section(assigns) do
    ~H"""
    <div class="hero-section flex-grow bg-gradient-to-b from-purple-900 to-gray-900 md:p-16">
      <div class="container m-3 mx-auto px-4 md:px-0">
        <div class="flex flex-col items-center justify-between space-y-8 md:flex-row md:space-x-8 md:space-y-0">
          <div class="mb-8 md:mb-0 md:w-1/2">
            <h1 class="mb-4 text-3xl md:text-6xl">
              Magisprite
            </h1>
            <p class="mb-8 text-xl">
              Generate pixel-art sprites with AI, then resize and re-palette them right in the browser.
            </p>
            <.link
              class="inline-block px-6 py-3 mt-4 bg-purple-600 text-white font-semibold rounded-lg hover:bg-purple-500 transition duration-300"
              href={~p"/creator"}
            >
              Open the creator
            </.link>
          </div>
          <div class="rounded-lg border-4 border-purple-800 bg-white bg-opacity-5 md:w-1/2">
            <div class="mb-4 text-center">
              <h2 class="mb-2 text-2xl">
                Example sprites
              </h2>
              <p class="text-purple-300">
                Generated with Magisprite
              </p>
            </div>
            <!-- SpriteGrid Hook Integration -->
            <.live_component
              id="sprite-grid-component"
              module={MagispriteWeb.LiveComponents.SpriteGrid}
              sprites={@sprites}
            />
          </div>
        </div>
      </div>
    </div>
    """
  end

  defp features(assigns) do
    ~H"""
    <div class="container mx-auto px-4">
      <h2 class="mb-12 text-center text-4xl">
        Features
      </h2>
      <div class="grid grid-cols-1 items-center justify-items-center gap-8 md:grid-cols-2 lg:grid-cols-4">
        <FeatureCard.feature_card
          icon="hero-bolt"
          title="Fast Generation"
          description="A sprite from a one-line prompt in a few seconds."
        />
        <FeatureCard.feature_card
          icon="hero-paint-brush"
          title="Customizable"
          description="Resize and reduce colours live, in the browser."
        />
        <FeatureCard.feature_card
          icon="hero-arrow-down-tray"
          title="Versions & export"
          description="Save each edit as a version and download any of them."
        />
        <FeatureCard.feature_card
          icon="hero-squares-2x2"
          title="Multiple Sizes"
          description="Export at 128, 256 or 512 pixels."
        />
      </div>
    </div>
    """
  end

  defp fetch_placeholder_sprites do
    [
      %SpriteInfo{
        prompt: "A dragon breathing fire on a cloud",
        source: ~p"/images/examples/dragon.png",
        size: 256
      },
      %SpriteInfo{
        prompt: "A farmer holding a watering can",
        source: ~p"/images/examples/farmer.png",
        size: 128
      },
      %SpriteInfo{
        prompt: "An elven wizard with a bushy beard casting lightning magic",
        source: ~p"/images/examples/wizard.png",
        size: 128
      }
    ]
  end
end
