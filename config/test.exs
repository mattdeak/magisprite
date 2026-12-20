import Config

# Only in tests, remove the complexity from the password hashing algorithm
config :bcrypt_elixir, :log_rounds, 1

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :magisprite, Magisprite.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "magisprite_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :magisprite, MagispriteWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "+FIgPFgboCbvEcd+KUBLXMJvO0/Q+CYfspBPvCYzrEfnzUHOiZVHLUcnvhuI+OhM",
  server: false

# In test we don't send emails
config :magisprite, Magisprite.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Keep test uploads out of the working tree
config :magisprite, Magisprite.Storage,
  root: Path.join(System.tmp_dir!(), "magisprite_test_uploads"),
  req_options: [plug: {Req.Test, Magisprite.Storage}, retry: false]

# AI calls are stubbed with Req.Test in tests; no real requests are made.
config :magisprite, Magisprite.ImageGenUtils,
  api_token: "test-token",
  req_options: [plug: {Req.Test, Magisprite.ImageGenUtils}, retry: false]

config :magisprite, Magisprite.LlmUtils,
  api_key: nil,
  req_options: [plug: {Req.Test, Magisprite.LlmUtils}, retry: false]
