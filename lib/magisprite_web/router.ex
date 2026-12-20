defmodule MagispriteWeb.Router do
  use MagispriteWeb, :router

  import MagispriteWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {MagispriteWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user
  end

  pipeline :user_layout do
    plug :put_root_layout, html: {MagispriteWeb.Layouts, :user}
  end

  scope "/", MagispriteWeb do
    pipe_through :browser

    live_session :default,
      layout: false,
      on_mount: [{MagispriteWeb.UserAuth, :mount_current_user}] do
      live "/", LandingLive
    end
  end

  ## Authentication routes
  scope "/", MagispriteWeb do
    pipe_through [:browser, :redirect_if_user_is_authenticated]

    live_session :redirect_if_user_is_authenticated,
      on_mount: [{MagispriteWeb.UserAuth, :redirect_if_user_is_authenticated}] do
      live "/users/register", UserRegistrationLive, :new
      live "/users/log_in", UserLoginLive, :new
      live "/users/reset_password", UserForgotPasswordLive, :new
      live "/users/reset_password/:token", UserResetPasswordLive, :edit
    end

    post "/users/log_in", UserSessionController, :create
  end

  scope "/", MagispriteWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{MagispriteWeb.UserAuth, :ensure_authenticated}] do
      live "/users/settings", UserSettingsLive, :edit
      live "/users/settings/confirm_email/:token", UserSettingsLive, :confirm_email
      live "/creator", CreatorLive
      live "/generations", GenerationsLive
    end

    get "/media/*path", MediaController, :show
  end

  scope "/", MagispriteWeb do
    pipe_through [:browser]

    delete "/users/log_out", UserSessionController, :delete

    live_session :current_user,
      on_mount: [{MagispriteWeb.UserAuth, :mount_current_user}] do
      live "/users/confirm/:token", UserConfirmationLive, :edit
      live "/users/confirm", UserConfirmationInstructionsLive, :new
    end
  end

  # Development-only tools: LiveDashboard and the Swoosh mailbox preview,
  # where password-reset and confirmation emails can be read locally.
  if Application.compile_env(:magisprite, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: MagispriteWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
