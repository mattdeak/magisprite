defmodule MagispriteWeb.Nav do
  use MagispriteWeb, :html

  def nav(assigns) do
    ~H"""
    <nav
      role="navigation"
      aria-label="Main navigation"
      class="bg-gray-900 shadow-lg border-b border-purple-800/30"
    >
      <div class="container mx-auto px-4">
        <div class="flex items-center justify-between h-16">
          <!-- Logo/Brand -->
          <div class="flex items-center">
            <a href={~p"/"} class="flex items-center space-x-2" aria-label="Magisprite home">
              <div class="w-8 h-8 bg-purple-600 rounded-lg flex items-center justify-center">
                <.icon name="hero-sparkles" class="w-6 h-6 text-white" aria-hidden="true" />
              </div>
              <span class="hidden md:inline text-xl font-bold text-white">Magisprite</span>
            </a>
          </div>
          <!-- Mobile Menu Button -->
          <div class="md:hidden">
            <button
              phx-click={JS.toggle(to: "#mobile-menu")}
              phx-window-resize={JS.hide(to: "#mobile-menu")}
              aria-expanded="false"
              aria-controls="mobile-menu"
              aria-label="Toggle mobile menu"
              class="text-gray-300 hover:text-white"
            >
              <.icon name="hero-bars-3" class="w-6 h-6" aria-hidden="true" />
            </button>
          </div>
          <!-- Mobile Menu -->
          <div
            id="mobile-menu"
            class="md:hidden hidden fixed top-16 left-0 right-0 transition-all duration-200 ease-in-out z-50 transform origin-top"
            phx-click-away={JS.hide(to: "#mobile-menu")}
            phx-window-resize={JS.hide(to: "#mobile-menu")}
            data-show={JS.add_class("translate-y-0 opacity-100", to: "#mobile-menu")}
            data-hide={JS.add_class("-translate-y-2 opacity-0", to: "#mobile-menu")}
            role="menu"
            aria-label="Mobile navigation menu"
          >
            <div class="bg-gray-800/95 backdrop-blur-sm shadow-lg border-t border-purple-800/30">
              <div class="container mx-auto">
                <div class="px-4 py-4 space-y-2">
                  <%= if @current_user do %>
                    <.link
                      href={~p"/creator"}
                      role="menuitem"
                      class="block text-gray-200 hover:text-white hover:bg-purple-800/30 px-4 py-3 rounded-lg transition-colors duration-200"
                    >
                      <div class="flex items-center space-x-3">
                        <.icon name="hero-sparkles" class="w-5 h-5 text-purple-400" />
                        <span>Creator</span>
                      </div>
                    </.link>
                    <.link
                      href={~p"/generations"}
                      role="menuitem"
                      class="block text-gray-200 hover:text-white hover:bg-purple-800/30 px-4 py-3 rounded-lg transition-colors duration-200"
                    >
                      <div class="flex items-center space-x-3">
                        <.icon name="hero-photo" class="w-5 h-5 text-purple-400" />
                        <span>Generations</span>
                      </div>
                    </.link>
                  <% end %>
                </div>
              </div>
            </div>
          </div>
          <!-- Desktop Navigation -->
          <div
            class="hidden md:flex items-center space-x-8"
            role="menubar"
            aria-label="Main navigation menu"
          >
            <%= if @current_user do %>
              <.link
                href={~p"/creator"}
                role="menuitem"
                class="text-gray-300 hover:text-white hover:bg-purple-800/20 px-3 py-2 rounded-md transition"
              >
                Creator
              </.link>
              <.link
                href={~p"/generations"}
                role="menuitem"
                class="text-gray-300 hover:text-white hover:bg-purple-800/20 px-3 py-2 rounded-md transition"
              >
                Generations
              </.link>
            <% end %>
          </div>
          <!-- Right side - Account -->
          <div class="flex items-center space-x-4">
            <%= if @current_user do %>
              <!-- User Menu -->
              <div class="relative">
                <button
                  phx-click={
                    JS.toggle(
                      to: "#user-menu",
                      in: {"ease-out duration-100", "opacity-0 scale-95", "opacity-100 scale-100"},
                      out: {"ease-in duration-75", "opacity-100 scale-100", "opacity-0 scale-95"}
                    )
                  }
                  class="flex items-center space-x-2 text-gray-300 hover:text-white"
                  aria-expanded="false"
                  aria-haspopup="true"
                  aria-controls="user-menu"
                  aria-label="User menu"
                >
                  <span
                    class="w-8 h-8 rounded-full bg-purple-800 text-purple-100 flex items-center justify-center font-semibold uppercase"
                    aria-hidden="true"
                  >
                    {String.first(@current_user.email)}
                  </span>
                  <.icon name="hero-chevron-down" class="w-4 h-4" aria-hidden="true" />
                </button>

                <div
                  id="user-menu-backdrop"
                  phx-click={JS.hide(to: "#user-menu") |> JS.hide(to: "#user-menu-backdrop")}
                  class="fixed inset-0 hidden"
                />

                <div
                  id="user-menu"
                  role="menu"
                  aria-label="User menu"
                  class="absolute right-0 mt-2 w-48 bg-gray-800 rounded-md shadow-lg py-1 hidden transition-all transform origin-top-right duration-75 z-10"
                  phx-click-away={JS.hide(to: "#user-menu") |> JS.hide(to: "#user-menu-backdrop")}
                >
                  <p class="px-4 py-2 text-xs text-gray-400 truncate border-b border-gray-700">
                    {@current_user.email}
                  </p>
                  <.link
                    href={~p"/users/settings"}
                    role="menuitem"
                    class="block px-4 py-2 text-sm text-gray-300 hover:bg-purple-800/20"
                  >
                    Settings
                  </.link>
                  <.link
                    href={~p"/users/log_out"}
                    method="delete"
                    role="menuitem"
                    class="block px-4 py-2 text-sm text-gray-300 hover:bg-purple-800/20"
                  >
                    Log out
                  </.link>
                </div>
              </div>
            <% else %>
              <.link
                href={~p"/users/register"}
                class="text-gray-300 hover:text-white hover:bg-purple-800/20 px-3 py-2 rounded-md transition"
                role="menuitem"
              >
                Register
              </.link>
              <.link
                href={~p"/users/log_in"}
                class="bg-purple-600 hover:bg-purple-700 text-white px-4 py-2 rounded-md transition"
                role="menuitem"
              >
                Log in
              </.link>
            <% end %>
          </div>
        </div>
      </div>
    </nav>
    """
  end
end
